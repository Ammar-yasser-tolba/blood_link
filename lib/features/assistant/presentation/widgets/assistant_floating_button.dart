import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

import 'package:blood_link/core/navigation/app_navigator.dart';
import 'package:blood_link/core/theme/bl_colors.dart';
import 'package:blood_link/core/theme/bl_theme.dart';
import 'package:blood_link/core/utils/phone_launcher.dart';
import 'package:blood_link/core/widgets/bl/bl_card.dart';
import 'package:blood_link/features/assistant/domain/services/assistant_nav_tracker.dart';
import 'package:blood_link/features/assistant/presentation/screens/ai_chat_screen.dart';
import 'package:blood_link/features/assistant/presentation/services/screen_reader_registry.dart';
import 'package:blood_link/features/assistant/data/services/screen_content_registry.dart';
import 'package:blood_link/features/auth/data/services/auth_service.dart';
import 'package:blood_link/features/notifications/data/services/app_prefs.dart';
import 'package:blood_link/features/notifications/presentation/services/in_app_banner.dart';
import 'package:blood_link/l10n/app_strings.dart';
import 'assistant_commands.dart';

/// Screens where the floating assistant must stay hidden (pre-auth /
/// onboarding flow only — it appears everywhere else once signed in).
/// Keys are route names (`runtimeType.toString()`), matching
/// [AssistantNavTracker.currentScreenName].
final Set<String> _hiddenScreenNames = <String>{
  'SplashScreen',
  // The splash route is named '/' — the button must not float over it.
  '/',
  'Welcome',
  'LoginScreen',
  'SignUpScreen',
  'VerificationCodeScreen',
  'ForgetPasswordScreen',
  // The assistant is redundant on its own chat screen and the button
  // can cover the composer.
  'AiChatScreen',
};

/// A context BELOW the root Navigator (the Overlay's) — valid for
/// `Navigator.of`, `showModalBottomSheet`, `AppNavigator.push` and
/// `ScaffoldMessenger`. The floating button's own context sits ABOVE
/// the Navigator inside MaterialApp's builder, so it cannot be used.
BuildContext? _rootNavContext() =>
    InAppBanner.navigatorKey?.currentState?.overlay?.context;

/// Floating accessibility assistant button (Phase 3): a 44 px draggable
/// circle shown only when signed in, enabled in prefs, and the current
/// route is not an auth/onboarding screen.
class AssistantFloatingButton extends StatefulWidget {
  const AssistantFloatingButton({super.key});

  @override
  State<AssistantFloatingButton> createState() =>
      _AssistantFloatingButtonState();
}

class _AssistantFloatingButtonState extends State<AssistantFloatingButton> {
  double _dy = 0;
  bool _authSignedIn = AuthService.isSignedIn;
  StreamSubscription<User?>? _authSub;
  String? _lastScreen;

  @override
  void initState() {
    super.initState();
    _authSub = FirebaseAuth.instance.authStateChanges().listen((User? u) {
      if (mounted) setState(() => _authSignedIn = u != null);
    });
    // The drag offset used to leak across screens — a button dragged low
    // on one page popped back mid-screen on the next. Reset on nav.
    AssistantNavTracker.currentScreenName.addListener(_onScreenChanged);
  }

  void _onScreenChanged() {
    final String? name = AssistantNavTracker.currentScreenName.value;
    if (name != _lastScreen) {
      _lastScreen = name;
      if (mounted && _dy != 0) setState(() => _dy = 0);
    }
  }

  @override
  void dispose() {
    AssistantNavTracker.currentScreenName.removeListener(_onScreenChanged);
    _authSub?.cancel();
    super.dispose();
  }

  bool get _visible {
    if (!_authSignedIn) return false;
    if (!AppPrefs.assistantEnabledListenable.value) return false;
    // Hide while a dialog / bottom sheet / popup is on top.
    if (AssistantRouteObserver.overlayRoutesActive.value > 0) return false;
    final String? name = AssistantNavTracker.currentScreenName.value;
    if (name == null) return false;
    return !_hiddenScreenNames.contains(name);
  }

  Future<void> _openSheet() async {
    final BuildContext? root = _rootNavContext();
    if (root == null) return;
    await showModalBottomSheet<void>(
      context: root,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext sheetContext) => const _AssistantSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String?>(
      valueListenable: AssistantNavTracker.currentScreenName,
      builder: (BuildContext context, String? _, Widget? child) {
        return ValueListenableBuilder<bool>(
          valueListenable: AppPrefs.assistantEnabledListenable,
          builder: (BuildContext context, bool enabled, Widget? child2) {
            return ValueListenableBuilder<int>(
              valueListenable:
                  AssistantRouteObserver.overlayRoutesActive,
              builder: (BuildContext context, int overlay, Widget? child3) {
            if (!_visible) return const SizedBox.shrink();
            // Keyboard-aware + clamped: the button can never leave the
            // screen. usable = height minus the on-screen keyboard; the
            // top offset stays within [120, usable - 52] so the 44 px
            // circle plus its margin always fits above the keyboard.
            final double usable = MediaQuery.of(context).size.height -
                MediaQuery.of(context).viewInsets.bottom;
            final double maxDy = usable - 172;
            final double clampedDy =
                _dy.clamp(0.0, maxDy > 0 ? maxDy : 0.0).toDouble();
            return PositionedDirectional(
              end: 16,
              top: 120 + clampedDy,
              child: GestureDetector(
                onPanUpdate: (DragUpdateDetails d) {
                  setState(() {
                    _dy += d.delta.dy;
                    final double limit = maxDy;
                    if (_dy < 0) _dy = 0;
                    if (_dy > limit) _dy = limit > 0 ? limit : 0;
                  });
                },
                child: Semantics(
                  button: true,
                  label: t(context, 'Assistant'),
                  child: Opacity(
                    opacity: 0.7,
                    child: Material(
                      color: context.bl.crimson,
                      shape: const CircleBorder(),
                      elevation: 4,
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: _openSheet,
                        child: const SizedBox(
                          width: 44,
                          height: 44,
                          child: Icon(
                            Icons.accessibility_new_rounded,
                            color: Colors.white,
                            size: 24,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
              },
            );
          },
        );
      },
    );
  }
}

/// Bottom sheet with the three assistant actions.
class _AssistantSheet extends StatefulWidget {
  const _AssistantSheet();

  @override
  State<_AssistantSheet> createState() => _AssistantSheetState();
}

class _AssistantSheetState extends State<_AssistantSheet> {
  final FlutterTts _tts = FlutterTts();
  final SpeechToText _speech = SpeechToText();
  bool _speechReady = false;
  bool _listening = false;

  @override
  void initState() {
    super.initState();
    _initSpeech();
    _initTts();
  }

  Future<void> _initSpeech() async {
    try {
      _speechReady = await _speech.initialize(
        onError: (SpeechRecognitionError _) {
          // STT failures (no match, service died, permission revoked)
          // must never leave the mic button stuck in "Listening…".
          if (mounted && _listening) setState(() => _listening = false);
        },
        onStatus: (String status) {
          if ((status == 'done' || status == 'notListening') &&
              mounted) {
            setState(() => _listening = false);
          }
        },
      );
    } catch (_) {
      _speechReady = false;
    }
  }

  Future<void> _initTts() async {
    try {
      // Set the engine language from the APP locale up-front so Arabic UI
      // text is not misdetected as English by the per-string heuristic.
      await _tts.setLanguage(
          (AppPrefs.language ?? 'en') == 'ar' ? 'ar-EG' : 'en-US');
      await _tts.setSpeechRate(0.45);
      await _tts.awaitSpeakCompletion(false);
    } catch (_) {}
  }

  @override
  void dispose() {
    try {
      _tts.stop();
      _speech.stop();
    } catch (_) {}
    super.dispose();
  }

  bool _looksArabic(String text) {
    for (final int r in text.runes) {
      if (r >= 0x0600 && r <= 0x06FF) return true;
    }
    return false;
  }

  Future<void> _speakText(String text) async {
    try {
      await _tts.stop();
      await _tts.setLanguage(_looksArabic(text) ? 'ar-EG' : 'en-US');
      await _tts.speak(text);
    } catch (_) {}
  }

  // Capture the localized text BEFORE the sheet pops — after pop the
  // State is disposed and `context`/`t()` are no longer usable.
  String _speakKeyNow(String key) => t(context, key);

  // ---------- Actions ----------

  void _askAssistant() {
    final BuildContext? root = _rootNavContext();
    Navigator.of(context).pop();
    if (root != null) AppNavigator.push(root, const AiChatScreen());
  }

  void _readScreen() {
    final String? screenName =
        AssistantNavTracker.currentScreenName.value;
    final BuildContext? root = _rootNavContext();
    // Capture localized strings BEFORE the sheet pops — the State (and
    // its `context`) is disposed by pop().
    final String fallback = _speakKeyNow(
        ScreenReaderRegistry.summaryKeyFor(screenName));
    final String speakingLabel = _speakKeyNow('Speaking…');
    final String stopLabel = _speakKeyNow('Stop');
    Navigator.of(context).pop();
    // Small delay so the sheet finishes dismissing before speech starts.
    Future<void>.delayed(const Duration(milliseconds: 300), () async {
      String text = fallback;
      if (root != null && root.mounted) {
        try {
          final String? described =
              await ScreenContentRegistry.describe(root, screenName);
          if (described != null) text = described;
        } catch (_) {}
      }
      ScaffoldMessengerState? messenger;
      try {
        messenger = (root != null && root.mounted)
            ? ScaffoldMessenger.of(root)
            : null;
      } catch (_) {}
      // "Speaking… / tap to stop" affordance — a snackbar with a Stop
      // action while the utterance runs.
      messenger?.showSnackBar(SnackBar(
        content: Text(speakingLabel),
        duration: const Duration(minutes: 5),
        action: SnackBarAction(
          label: stopLabel,
          onPressed: () {
            try {
              _tts.stop();
            } catch (_) {}
            messenger?.hideCurrentSnackBar();
          },
        ),
      ));
      try {
        _tts.setCompletionHandler(() {
          try {
            messenger?.hideCurrentSnackBar();
          } catch (_) {}
        });
      } catch (_) {}
      await _speakText(text);
      // awaitSpeakCompletion is false → speak() returns immediately and
      // the completion handler is the ONLY early-dismiss path; on
      // platforms where it never fires the snackbar would sit for the
      // full 5 min. Fallback timer caps it at 2 minutes.
      Timer(const Duration(minutes: 2), () {
        try {
          messenger?.hideCurrentSnackBar();
        } catch (_) {}
      });
    });
  }

  Future<void> _voiceCommand() async {
    if (!_speechReady) {
      // Re-init WITH the same callbacks as _initSpeech — dropping them
      // here used to leave _listening stuck and errors silent.
      try {
        _speechReady = await _speech.initialize(
          onError: (SpeechRecognitionError _) {
            if (mounted && _listening) {
              setState(() => _listening = false);
            }
          },
          onStatus: (String status) {
            if ((status == 'done' || status == 'notListening') &&
                mounted) {
              setState(() => _listening = false);
            }
          },
        );
      } catch (_) {
        _speechReady = false;
      }
      if (!mounted) return;
      if (!_speechReady) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(t(context,
              'Speech recognition is not available on this device.')),
        ));
        return;
      }
    }
    final PermissionStatus status =
        await Permission.microphone.request();
    if (!mounted) return;
    if (!status.isGranted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(t(context,
            'Microphone permission is needed for voice input.')),
      ));
      return;
    }
    // listen() returns Future<dynamic> resolving to NOTHING — treating
    // its result as bool used to throw a TypeError that looked exactly
    // like "the mic button does nothing". Check isListening instead.
    try {
      await _speech.listen(
        onResult: (SpeechRecognitionResult r) {
          if (r.finalResult && r.recognizedWords.isNotEmpty) {
            _handleCommand(r.recognizedWords);
          }
        },
        listenOptions: SpeechListenOptions(
          localeId:
              (AppPrefs.language ?? 'en') == 'ar' ? 'ar_EG' : 'en_US',
          listenMode: ListenMode.confirmation,
          cancelOnError: true,
          partialResults: false,
          // Auto-stop so the mic never listens forever.
          listenFor: const Duration(seconds: 8),
          pauseFor: const Duration(seconds: 3),
        ),
      );
    } catch (_) {}
    if (!mounted) return;
    if (!_speech.isListening) {
      // listen() returned false or threw — STT gave no feedback at all
      // before, which looked like "the button does nothing".
      setState(() => _listening = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(t(context,
            'Speech recognition is not available on this device.')),
      ));
      return;
    }
    setState(() => _listening = true);
  }

  /// Phrase matching with WORD BOUNDARIES for Latin phrases — plain
  /// `contains` misfired constantly: 'help' matched 'helpful', 'health'
  /// shadowed longer assistant queries, '123' matched any number
  /// containing it, 'tag' matched 'vintage'. Arabic has no word
  /// boundaries in the same sense, so Arabic phrases keep substring
  /// matching (Arabic commands are short and unambiguous enough).
  static bool _phraseHits(String cmd, List<String> phrases) {
    for (final String p in phrases) {
      if (p.isEmpty) continue;
      final bool latin = RegExp(r'^[a-z0-9 ]+$').hasMatch(p);
      if (latin) {
        final RegExp re =
            RegExp('\\b${RegExp.escape(p)}\\b');
        if (re.hasMatch(cmd)) return true;
      } else if (cmd.contains(p)) {
        return true;
      }
    }
    return false;
  }

  void _handleCommand(String raw) {
    // A late finalResult can arrive after the sheet was dismissed —
    // every context use below would throw on the dead State.
    if (!mounted) return;
    final String cmd = raw.trim().toLowerCase();
    // Resolve everything BEFORE popping — the sheet State dies on pop.
    Widget? target;
    bool dialAmbulance = false;
    // Ambulance first — '123' and the Arabic terms are unambiguous.
    if (_phraseHits(cmd, <String>[
      'اسعاف',
      'إسعاف',
      'ambulance',
      '123'
    ])) {
      dialAmbulance = true;
    } else {
      // Ordered phrase map — first match wins (specific before generic).
      for (final AssistantCommand c in assistantCommands) {
        if (_phraseHits(cmd, c.phrases)) {
          target = c.screen;
          break;
        }
      }
    }
    final String notRecognized = t(context, 'Command not recognized');
    final String examples =
        t(context, 'For example: home, search, requests, inbox, settings.');
    final BuildContext? root = _rootNavContext();
    Navigator.of(context).pop();
    if (root == null) return;

    if (dialAmbulance) {
      launchPhoneDialer(root, '123');
      return;
    }
    if (target != null) {
      AppNavigator.push(root, target);
      return;
    }
    // Unmatched: speak the message + a few examples, reopen the sheet.
    _speakText('$notRecognized $examples');
    Future<void>.delayed(const Duration(milliseconds: 3500), () {
      _openSheetFromRoot();
    });
  }

  /// Reopens the sheet using the ROOT navigator context — the sheet's
  /// own context is gone after pop.
  void _openSheetFromRoot() {
    final BuildContext? root = _rootNavContext();
    if (root == null) return;
    showModalBottomSheet<void>(
      context: root,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext sheetContext) => const _AssistantSheet(),
    );
  }

  // ---------- Build ----------

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: BlCard(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              t(context, 'Assistant'),
              style: tt.titleSmall?.copyWith(
                color: c.ink,
                fontWeight: FontWeight.w800,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 14),
            _SheetAction(
              icon: Icons.chat_bubble_outline,
              label: t(context, 'Ask the assistant'),
              onTap: _askAssistant,
            ),
            const SizedBox(height: 8),
            _SheetAction(
              icon: Icons.volume_up_outlined,
              label: t(context, 'Read this screen'),
              onTap: _readScreen,
            ),
            const SizedBox(height: 8),
            _SheetAction(
              icon: _listening ? Icons.stop_rounded : Icons.mic_none_rounded,
              label: _listening
                  ? t(context, 'Listening…')
                  : t(context, 'Voice command'),
              onTap: _listening ? null : _voiceCommand,
            ),
          ],
        ),
        ),
      ),
    );
  }
}

class _SheetAction extends StatelessWidget {
  const _SheetAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    return InkWell(
      borderRadius: BorderRadius.circular(BlTheme.radiusCard),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: c.field,
          borderRadius: BorderRadius.circular(BlTheme.radiusCard),
        ),
        child: Row(
          children: <Widget>[
            Icon(icon, size: 20, color: c.crimson),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(color: c.ink),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
