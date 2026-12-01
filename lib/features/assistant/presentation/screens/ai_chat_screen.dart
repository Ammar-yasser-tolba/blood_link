import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

import 'package:blood_link/core/theme/bl_colors.dart';
import 'package:blood_link/core/theme/bl_theme.dart';
import 'package:blood_link/core/utils/date_formatter.dart';
import 'package:blood_link/core/widgets/bl/bl_card.dart';
import 'package:blood_link/core/widgets/bl/bl_top_bar.dart';
import 'package:blood_link/features/assistant/data/services/assistant_service.dart';
import 'package:blood_link/features/auth/presentation/models/user_model.dart';
import 'package:blood_link/features/auth/presentation/providers/user_provider.dart';
import 'package:blood_link/features/notifications/data/services/app_prefs.dart';
import 'package:blood_link/features/requests/data/services/donation_service.dart';
import 'package:blood_link/features/requests/data/services/pledge_service.dart';
import 'package:blood_link/l10n/app_strings.dart';

/// One rendered chat bubble (user or assistant, or a send-error card).
class _ChatMsg {
  _ChatMsg.user(this.text)
      : isUser = true,
        failed = false,
        fromKb = false;
  _ChatMsg.assistant(this.text, {this.fromKb = false})
      : isUser = false,
        failed = false;
  _ChatMsg.failure(this.text)
      : isUser = false,
        failed = true,
        fromKb = false;

  final bool isUser;
  final bool failed;

  /// True when the server answered from its knowledge base instantly —
  /// the bubble shows the "From the app" chip.
  final bool fromKb;

  /// Set when this user turn's send failed — excluded from the history
  /// payload so failed questions never reach the model as context.
  bool sendFailed = false;

  String text;
}

/// "Health Assistant" — bilingual AI chat backed by the local proxy in
/// `server/`. Voice in (STT), voice out (TTS per reply + auto-read
/// toggle), 5 s send cooldown, localized error cards.
class AiChatScreen extends StatefulWidget {
  const AiChatScreen({super.key});

  @override
  State<AiChatScreen> createState() => _AiChatScreenState();
}

class _AiChatScreenState extends State<AiChatScreen>
    with SingleTickerProviderStateMixin {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scroll = ScrollController();
  final List<_ChatMsg> _messages = <_ChatMsg>[];
  final FlutterTts _tts = FlutterTts();
  final SpeechToText _speech = SpeechToText();

  bool _sending = false;
  bool _listening = false;
  bool _autoRead = false;
  bool _speechReady = false;

  /// Keeps the auto-read switch live when Settings changes it while
  /// this screen is open.
  void _onAutoReadPrefChanged() {
    final bool v = AppPrefs.assistantAutoReadListenable.value;
    if (v != _autoRead && mounted) setState(() => _autoRead = v);
  }

  /// Field content captured when dictation starts — speech results are
  /// APPENDED to it so typed text is never clobbered.
  String _beforeListenText = '';

  /// Drives the three-dot typing indicator.
  late final AnimationController _dots = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat();

  @override
  void initState() {
    super.initState();
    _autoRead = AppPrefs.assistantAutoReadListenable.value;
    AppPrefs.assistantAutoReadListenable
        .addListener(_onAutoReadPrefChanged);
    _initSpeech();
    _initTts();
  }

  Future<void> _initSpeech() async {
    try {
      _speechReady = await _initSpeechEngine();
    } catch (_) {
      _speechReady = false;
    }
  }

  /// Single initialize path — the status/error callbacks must be passed
  /// EVERY time (including the lazy re-init in [_toggleListen]) or the
  /// listening flag gets stuck true and the mic stays disabled.
  Future<bool> _initSpeechEngine() => _speech.initialize(
        onError: (_) {},
        onStatus: (String status) {
          if (status == 'done' || status == 'notListening') {
            if (mounted) setState(() => _listening = false);
          }
        },
      );

  Future<void> _initTts() async {
    try {
      await _tts.setLanguage('en-US');
      await _tts.setSpeechRate(0.45);
      await _tts.awaitSpeakCompletion(false);
    } catch (_) {}
  }

  @override
  void dispose() {
    AppPrefs.assistantAutoReadListenable
        .removeListener(_onAutoReadPrefChanged);
    _dots.dispose();
    _controller.dispose();
    _scroll.dispose();
    try {
      _tts.stop();
      _speech.stop();
    } catch (_) {}
    super.dispose();
  }

  // ---------- Send ----------

  Future<void> _send([String? textOverride]) async {
    final String text = (textOverride ?? _controller.text).trim();
    if (text.isEmpty || _sending) return;
    if (AssistantService.coolingDown) {
      _showError(t(context, 'Please wait a few seconds before sending again.'));
      return;
    }
    // Build history BEFORE adding the new user bubble — otherwise the
    // question reaches the server twice (once in `message`, once as the
    // last history turn). Failed sends are excluded so they never pollute
    // the context the model sees.
    final List<AssistantTurn> history = <AssistantTurn>[
      for (final _ChatMsg m in _messages)
        if (!m.failed && !m.sendFailed)
          AssistantTurn(isUser: m.isUser, text: m.text),
    ];
    setState(() {
      _sending = true;
      _messages.add(_ChatMsg.user(text));
    });
    // Retry bypasses the composer — a draft the user typed after the
    // failure must not be clobbered (or sent) by the retry.
    if (textOverride == null) _controller.clear();
    _scrollToEnd();
    // Capture before any await — context must not be used across gaps.
    final String language = AppPrefs.language ??
        Localizations.localeOf(context).languageCode;

    try {
      final AssistantReply reply = await AssistantService.chat(
        text,
        history: history,
        language: language,
        personal: await _personalContext(language),
      );
      if (!mounted) return;
      setState(() {
        _messages.add(_ChatMsg.assistant(reply.text,
            fromKb: reply.fromKnowledgeBase));
        _sending = false;
      });
      _scrollToEnd();
      if (_autoRead) _speak(reply.text);
    } on AssistantRateLimitedException {
      _failSend('Too many requests — please try again in a moment.');
    } on AssistantNotConfiguredException {
      _failSend('The assistant is not configured on the server yet.');
    } on AssistantQuotaException {
      _failSend('Assistant limit reached — please try again later.');
    } on AssistantTimeoutException {
      _failSend('The assistant is taking too long. Please try again.');
    } on AssistantOfflineException {
      _failSend('No connection to the assistant server.');
    } catch (_) {
      _failSend('Something went wrong. Please try again.');
    }
  }

  /// Gathers the signed-in user's OWN data for the personal layer:
  /// blood group (profile), last donation date, open pledge count and
  /// language. Every field comes from the current user — never another
  /// user's data — and the server never stores it.
  Future<Map<String, Object?>> _personalContext(String language) async {
    try {
      final UserModel user = context.read<UserProvider>().user;
      int openPledges = 0;
      DateTime? lastDonation;
      try {
        final docs = await PledgeService
            .myPledgesIndexStream()
            .first
            .timeout(const Duration(seconds: 4));
        // pledge_index docs carry NO status field — counting 'pending'
        // treated pledges on fulfilled/closed requests as open. Resolve
        // the actual request status for a correct open-pledge count.
        final List<String> requestIds = docs
            .map((d) => d.data()['requestId'] as String? ?? '')
            .where((String id) => id.isNotEmpty)
            .take(50)
            .toList(growable: false);
        final FirebaseFirestore fs = FirebaseFirestore.instance;
        for (var i = 0; i < requestIds.length; i += 10) {
          final List<Future<DocumentSnapshot<Map<String, dynamic>>>>
              gets = requestIds
                  .skip(i)
                  .take(10)
                  .map((String id) =>
                      fs.collection('requests').doc(id).get())
                  .toList(growable: false);
          final List<DocumentSnapshot<Map<String, dynamic>>> snaps =
              await Future.wait(gets);
          openPledges += snaps.where((s) {
            final Map<String, dynamic>? m = s.data();
            if (m?['status'] != 'open') return false;
            // Same end-of-day + 7-day grace as BloodRequestModel
            // .isExpired — an expired-but-open request must not count.
            final DateTime? by = parseStoredDate(m?['neededBy']);
            if (by == null) return true;
            final DateTime endOfNeededDay =
                DateTime(by.year, by.month, by.day + 1);
            return !endOfNeededDay
                .isBefore(DateTime.now().subtract(const Duration(days: 7)));
          }).length;
        }
      } catch (_) {}
      try {
        final donations = await DonationService
            .donationsStream()
            .first
            .timeout(const Duration(seconds: 4));
        for (final d in donations) {
          final DateTime? at = d.createdAt;
          if (at != null) {
            lastDonation = at;
            break; // stream is newest-first
          }
        }
      } catch (_) {}
      return AssistantPersonalContext.fromUser(
        user,
        lastDonation: lastDonation,
        openPledges: openPledges,
        language: language,
      ).toJson();
    } catch (_) {
      return const <String, Object?>{};
    }
  }

  /// [key] is the English source string — resolved through t() only
  /// AFTER the mounted check, so a popped screen never touches a defunct
  /// context inside a catch block.
  void _failSend(String key) {
    if (!mounted) return;
    final String reason = t(context, key);
    setState(() {
      _sending = false;
      // Mark the user turn that just failed so the next history payload
      // excludes it — failed questions must not become model context.
      for (int i = _messages.length - 1; i >= 0; i--) {
        if (_messages[i].isUser) {
          _messages[i].sendFailed = true;
          break;
        }
      }
      _messages.add(_ChatMsg.failure(reason));
    });
    _scrollToEnd();
  }

  void _showError(String reason) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(reason)));
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  // ---------- Retry (re-sends the user message THAT failed) ----------

  /// [failIndex] is the index of the tapped error card. The old version
  /// grabbed the LATEST user message — after a later successful exchange
  /// it deleted the wrong turn and re-sent the wrong text.
  Future<void> _retry(int failIndex) async {
    // Re-entry guard: a retry tapped while another send is in flight
    // used to delete the exchange's bubbles and then have _send()
    // early-return on _sending — the question vanished with no error
    // card and no resend.
    if (_sending ||
        failIndex <= 0 ||
        failIndex >= _messages.length) {
      return;
    }
    // Validate BEFORE mutating: the tapped card must be an error card
    // (failed assistant turn) — a stale index from a double-tap must
    // not delete an innocent exchange.
    if (!_messages[failIndex].failed || _messages[failIndex].isUser) {
      return;
    }
    // The failed user turn sits immediately before its error card;
    // fall back to the nearest sendFailed user message defensively —
    // but never one at/after the error card itself.
    int userIndex = failIndex - 1;
    if (!_messages[userIndex].isUser ||
        !_messages[userIndex].sendFailed) {
      userIndex = -1;
      for (int i = failIndex - 1; i >= 0; i--) {
        if (_messages[i].isUser && _messages[i].sendFailed) {
          userIndex = i;
          break;
        }
      }
      if (userIndex < 0) return;
    }
    final String text = _messages[userIndex].text;
    if (text.isEmpty || AssistantService.coolingDown) return;
    setState(() {
      _messages.removeAt(failIndex); // error card first (higher index)
      _messages.removeAt(userIndex);
    });
    if (_controller.text.trim().isEmpty) {
      _controller.text = text;
      await _send();
    } else {
      // Keep the user's unsent draft — resend the failed text directly.
      await _send(text);
    }
  }

  // ---------- TTS ----------

  bool _looksArabic(String text) {
    for (final int r in text.runes) {
      if (r >= 0x0600 && r <= 0x06FF) return true;
    }
    return false;
  }

  Future<void> _speak(String text) async {
    try {
      await _tts.stop();
      await _tts.setLanguage(_looksArabic(text) ? 'ar-EG' : 'en-US');
      await _tts.speak(text);
    } catch (_) {}
  }

  void _toggleAutoRead(bool value) {
    setState(() => _autoRead = value);
    AppPrefs.setAssistantAutoRead(value);
    if (!value) {
      try {
        _tts.stop();
      } catch (_) {}
    }
  }

  // ---------- STT ----------

  /// Re-entry guard: the permission/init awaits below leave a window
  /// where a second tap starts a parallel listen session.
  bool _listenBusy = false;

  Future<void> _toggleListen() async {
    if (_listenBusy) return;
    if (_listening) {
      await _speech.stop();
      if (mounted) setState(() => _listening = false);
      return;
    }
    _listenBusy = true;
    try {
      await _toggleListenInner();
    } finally {
      _listenBusy = false;
    }
  }

  Future<void> _toggleListenInner() async {
    if (!_speechReady) {
      try {
        _speechReady = await _initSpeechEngine();
      } catch (_) {
        _speechReady = false;
      }
      if (!mounted) return;
      if (!_speechReady) {
        _showError(t(context, 'Speech recognition is not available on this device.'));
        return;
      }
    }
    // Runtime RECORD_AUDIO permission with a localized rationale first.
    final PermissionStatus status = await Permission.microphone.request();
    if (!status.isGranted) {
      if (mounted) {
        _showError(t(context,
            'Microphone permission is needed for voice input.'));
      }
      return;
    }
    if (!mounted) return;
    _beforeListenText = _controller.text;
    // listen() returns Future<dynamic> resolving to nothing — its result
    // is NOT a bool; check isListening after awaiting instead.
    try {
      await _speech.listen(
        onResult: (SpeechRecognitionResult r) {
          // Dictation mode: recognizedWords is cumulative for this listen
          // session, so rewriting base+words each partial result is
          // idempotent — typed text stays, speech appends after one space.
          if (!mounted) return;
          if (r.recognizedWords.isNotEmpty) {
            final String base = _beforeListenText.trimRight();
            _controller.text = base.isEmpty
                ? r.recognizedWords
                : '$base ${r.recognizedWords}';
            _controller.selection = TextSelection.collapsed(
                offset: _controller.text.length);
          }
        },
        listenOptions: SpeechListenOptions(
          localeId: (AppPrefs.language ?? 'en') == 'ar' ? 'ar_EG' : 'en_US',
          listenMode: ListenMode.dictation,
          cancelOnError: true,
          partialResults: true,
          listenFor: const Duration(seconds: 30),
          pauseFor: const Duration(seconds: 4),
        ),
      );
    } catch (_) {}
    if (mounted) setState(() => _listening = _speech.isListening);
  }

  // ---------- Build ----------

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    final double width = MediaQuery.of(context).size.width;

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            BlTopBar(
              title: t(context, 'Health Assistant'),
              actions: <Widget>[
                IconButton(
                  tooltip: _autoRead
                      ? t(context, 'Auto-read replies: on')
                      : t(context, 'Auto-read replies: off'),
                  icon: Icon(
                    _autoRead ? Icons.volume_up : Icons.volume_off,
                    color: _autoRead ? c.crimson : c.hint,
                  ),
                  onPressed: () => _toggleAutoRead(!_autoRead),
                ),
              ],
            ),
            // Fixed disclaimer banner.
            Container(
              width: double.infinity,
              color: c.badgeInfoBg,
              padding: const EdgeInsets.symmetric(
                  horizontal: 16, vertical: 8),
              child: Text(
                t(context,
                    'Informational only — not medical advice. In an emergency call 123.'),
                style: tt.bodySmall?.copyWith(
                  color: c.badgeInfoFg,
                  fontWeight: FontWeight.w600,
                ),
                textAlign: TextAlign.center,
              ),
            ),
            Expanded(
              child: ListView.builder(
                controller: _scroll,
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                itemCount: _messages.length + (_sending ? 1 : 0),
                itemBuilder: (BuildContext context, int index) {
                  if (index == _messages.length) {
                    return _TypingRow(controller: _dots);
                  }
                  final _ChatMsg m = _messages[index];
                  if (m.failed) {
                    return _ErrorCard(
                      reason: m.text,
                      onRetry: () => _retry(index),
                    );
                  }
                  return _Bubble(
                    msg: m,
                    maxWidth: width * 0.78,
                    onSpeak: m.isUser ? null : () => _speak(m.text),
                  );
                },
              ),
            ),
            _Composer(
              controller: _controller,
              sending: _sending,
              listening: _listening,
              onSend: _send,
              onMic: _toggleListen,
            ),
          ],
        ),
      ),
    );
  }
}

/// One chat bubble: user → end edge (bubbleOutgoing), assistant → start
/// edge (surface + fieldBorder). Assistant bubbles carry a speaker button.
class _Bubble extends StatelessWidget {
  const _Bubble({
    required this.msg,
    required this.maxWidth,
    this.onSpeak,
  });

  final _ChatMsg msg;
  final double maxWidth;
  final VoidCallback? onSpeak;

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    final bool rtl = Directionality.of(context) == TextDirection.rtl;

    final Widget bubble = Container(
      constraints: BoxConstraints(maxWidth: maxWidth),
      margin: const EdgeInsets.symmetric(vertical: 4),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: msg.isUser ? c.bubbleOutgoing : c.surface,
        borderRadius: BorderRadius.circular(BlTheme.radiusCard),
        border: msg.isUser ? null : Border.all(color: c.fieldBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            msg.text,
            style: tt.bodyMedium?.copyWith(
              color: msg.isUser ? Colors.white : c.ink,
              height: 1.35,
            ),
          ),
          if (msg.fromKb)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: c.primarySoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  t(context, 'From the app'),
                  style: tt.labelSmall?.copyWith(
                    color: c.crimson,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          if (onSpeak != null)
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: IconButton(
                tooltip: t(context, 'Read aloud'),
                icon: Icon(Icons.volume_up_outlined,
                    size: 18, color: c.hint),
                padding: EdgeInsets.zero,
                constraints:
                    const BoxConstraints(minWidth: 32, minHeight: 32),
                onPressed: onSpeak,
              ),
            ),
        ],
      ),
    );

    return Align(
      alignment: msg.isUser
          ? (rtl ? Alignment.centerLeft : Alignment.centerRight)
          : (rtl ? Alignment.centerRight : Alignment.centerLeft),
      child: bubble,
    );
  }
}

/// Three animated dots shown while the assistant is thinking.
class _TypingRow extends StatelessWidget {
  const _TypingRow({required this.controller});

  final AnimationController controller;

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(BlTheme.radiusCard),
          border: Border.all(color: c.fieldBorder),
        ),
        child: AnimatedBuilder(
          animation: controller,
          builder: (BuildContext context, _) {
            return Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                for (int i = 0; i < 3; i++)
                  _Dot(
                    phase: (controller.value + i / 3) % 1.0,
                    color: c.hint,
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.phase, required this.color});

  final double phase;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final double t = (1 - (phase * 2 - 1).abs()).clamp(0.0, 1.0);
    return Container(
      width: 7,
      height: 7,
      margin: const EdgeInsets.symmetric(horizontal: 2),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withValues(alpha: 0.35 + 0.65 * t),
      ),
    );
  }
}

/// Inline error card with the localized reason + Retry button.
class _ErrorCard extends StatelessWidget {
  const _ErrorCard({required this.reason, required this.onRetry});

  final String reason;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: BlCard(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        borderColor: c.badgeUrgentFg.withValues(alpha: 0.4),
        child: Row(
          children: <Widget>[
            Icon(Icons.error_outline, size: 18, color: c.badgeUrgentFg),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                reason,
                style: tt.bodySmall?.copyWith(color: c.ink),
              ),
            ),
            TextButton(
              onPressed: onRetry,
              child: Text(t(context, 'Retry')),
            ),
          ],
        ),
      ),
    );
  }
}

/// Bottom composer: rounded field + mic (STT, pulsing while listening)
/// + send button.
class _Composer extends StatelessWidget {
  const _Composer({
    required this.controller,
    required this.sending,
    required this.listening,
    required this.onSend,
    required this.onMic,
  });

  final TextEditingController controller;
  final bool sending;
  final bool listening;
  final VoidCallback onSend;
  final VoidCallback onMic;

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    return Container(
      color: c.surface,
      padding: EdgeInsets.only(
        left: 12,
        right: 12,
        top: 8,
        bottom: MediaQuery.of(context).viewInsets.bottom + 8,
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: TextField(
              controller: controller,
              minLines: 1,
              maxLines: 4,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => onSend(),
              decoration: InputDecoration(
                hintText: t(context, 'Ask about blood donation…'),
                hintStyle: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(color: c.hint),
                filled: true,
                fillColor: c.field,
                contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 10),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide(color: c.fieldBorder),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide(color: c.fieldBorder),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide(color: c.crimson),
                ),
              ),
            ),
          ),
          const SizedBox(width: 6),
          _MicButton(listening: listening, onTap: onMic),
          const SizedBox(width: 4),
          IconButton.filled(
            tooltip: t(context, 'Send'),
            onPressed: sending ? null : onSend,
            icon: sending
                ? SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: c.onPrimary,
                    ),
                  )
                : Icon(Icons.send_rounded, color: c.onPrimary),
          ),
        ],
      ),
    );
  }
}

/// Mic button with a pulsing ring while listening.
class _MicButton extends StatefulWidget {
  const _MicButton({required this.listening, required this.onTap});

  final bool listening;
  final VoidCallback onTap;

  @override
  State<_MicButton> createState() => _MicButtonState();
}

class _MicButtonState extends State<_MicButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void initState() {
    super.initState();
    if (widget.listening) _pulse.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(_MicButton old) {
    super.didUpdateWidget(old);
    if (widget.listening && !_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    } else if (!widget.listening && _pulse.isAnimating) {
      _pulse.stop();
      _pulse.value = 0;
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    return AnimatedBuilder(
      animation: _pulse,
      builder: (BuildContext context, Widget? child) {
        return Stack(
          alignment: Alignment.center,
          children: <Widget>[
            if (widget.listening)
              Container(
                width: 44 + 10 * _pulse.value,
                height: 44 + 10 * _pulse.value,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: c.crimson.withValues(alpha: 0.25 * (1 - _pulse.value)),
                ),
              ),
            child!,
          ],
        );
      },
      child: IconButton(
        tooltip: widget.listening
            ? t(context, 'Stop listening')
            : t(context, 'Voice input'),
        style: IconButton.styleFrom(
          backgroundColor: widget.listening ? c.crimson : c.primarySoft,
        ),
        onPressed: widget.onTap,
        icon: Icon(
          widget.listening ? Icons.stop_rounded : Icons.mic_none_rounded,
          color: widget.listening ? Colors.white : c.crimson,
        ),
      ),
    );
  }
}
