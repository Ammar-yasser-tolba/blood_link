import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:blood_link/features/assistant/data/core/constants/assistant_config.dart';
import 'package:blood_link/features/auth/presentation/models/user_model.dart';

/// Shared base for the typed assistant exceptions (lets callers catch
/// them all with one type when they only need "it failed").
abstract class AssistantException implements Exception {
  const AssistantException();
}

/// Thrown when the server has no GEMINI_API_KEY configured.
class AssistantNotConfiguredException extends AssistantException {
  const AssistantNotConfiguredException();
}

/// Thrown when the upstream Gemini quota is exhausted (HTTP 429).
class AssistantQuotaException extends AssistantException {
  const AssistantQuotaException();
}

/// Thrown when the client-side send cooldown is still active.
class AssistantRateLimitedException extends AssistantException {
  const AssistantRateLimitedException();
}

/// Thrown when the device cannot reach the server at all.
class AssistantOfflineException extends AssistantException {
  const AssistantOfflineException();
}

/// Thrown for any other upstream/server failure.
class AssistantUpstreamException extends AssistantException {
  const AssistantUpstreamException();
}

/// Thrown on HTTP 504 — the upstream model took too long.
class AssistantTimeoutException extends AssistantException {
  const AssistantTimeoutException();
}

/// One assistant reply plus where it came from ('kb' instant answer or
/// 'ai' Gemini) so the UI can show the "From the app" chip.
class AssistantReply {
  const AssistantReply({
    required this.text,
    required this.source,
    this.topic,
  });

  final String text;

  /// 'kb' (knowledge-base instant answer) or 'ai' (Gemini).
  final String source;
  final String? topic;

  bool get fromKnowledgeBase => source == 'kb';
}

/// The signed-in user's OWN data sent with each question so the server
/// can personalize answers ("when can I donate again?"). Built ONLY from
/// the current user's record — never other users' data — and the server
/// forwards it for the single request without logging or storing it.
class AssistantPersonalContext {
  const AssistantPersonalContext({
    this.bloodGroup,
    this.lastDonation,
    this.openPledges = 0,
    this.language,
  });

  final String? bloodGroup;
  final DateTime? lastDonation;
  final int openPledges;
  final String? language;

  /// Builds the context from the CURRENT user's own [user] record plus
  /// their own pledge/donation aggregates. Every field comes from the
  /// signed-in user — no other user's data can enter here.
  factory AssistantPersonalContext.fromUser(
    UserModel user, {
    DateTime? lastDonation,
    int openPledges = 0,
    String? language,
  }) {
    return AssistantPersonalContext(
      bloodGroup: user.bloodGroup,
      lastDonation: lastDonation,
      openPledges: openPledges,
      language: language,
    );
  }

  /// Wire format for `personal` in the chat request. Empty fields are
  /// omitted so the server only sees real values.
  Map<String, Object?> toJson() => <String, Object?>{
        if ((bloodGroup ?? '').trim().isNotEmpty) 'bloodGroup': bloodGroup,
        if (lastDonation != null)
          'lastDonation': lastDonation!.toIso8601String(),
        if (openPledges > 0) 'openPledges': openPledges,
        if ((language ?? '').trim().isNotEmpty) 'language': language,
      };
}

/// One chat turn kept in memory for context (role + text only).
class AssistantTurn {
  const AssistantTurn({required this.isUser, required this.text});

  final bool isUser;
  final String text;
}

/// Thin client for the local assistant proxy (`POST /assistant/chat`).
///
/// Keeps a session history (max 12 turns) so follow-up questions have
/// context. Errors are mapped to typed exceptions; the base URL and any
/// server details are NEVER surfaced to the UI.
class AssistantService {
  AssistantService._();

  static const int _historyCap = 12;
  static const Duration _sendCooldown = Duration(seconds: 5);

  static final List<AssistantTurn> _history = <AssistantTurn>[];
  static DateTime? _lastSendAt;

  /// Full conversation history (oldest first), for the UI if needed.
  static List<AssistantTurn> get history =>
      List<AssistantTurn>.unmodifiable(_history);

  /// Clears the in-memory session history and cooldown — called on
  /// sign-out so the next account never inherits this session.
  static void reset() {
    _history.clear();
    _lastSendAt = null;
  }

  /// Clears the in-memory session history.
  static void clearHistory() => _history.clear();

  /// Whether the 5-second client cooldown is still running.
  static bool get coolingDown {
    final DateTime? last = _lastSendAt;
    if (last == null) return false;
    return DateTime.now().difference(last) < _sendCooldown;
  }

  /// Remaining cooldown, or zero when ready to send again.
  static Duration get cooldownRemaining {
    final DateTime? last = _lastSendAt;
    if (last == null) return Duration.zero;
    final Duration left = _sendCooldown - DateTime.now().difference(last);
    return left.isNegative ? Duration.zero : left;
  }

  /// Sends [message] and returns the assistant reply. Throws one of the
  /// typed exceptions above on failure; [message] is NOT recorded on
  /// failure so the user can retry cleanly and failed turns never pollute
  /// the history payload.
  ///
  /// [language] is the real app locale ('ar'/'en'); [personal] carries
  /// the signed-in user's own data (see [AssistantPersonalContext]).
  static Future<AssistantReply> chat(
    String message, {
    required List<AssistantTurn> history,
    String language = 'en',
    Map<String, Object?>? personal,
  }) async {
    if (coolingDown) throw const AssistantRateLimitedException();
    final String text = message.trim();
    if (text.isEmpty) throw const AssistantUpstreamException();
    // Claim the cooldown slot BEFORE the await: two concurrent chat()
    // calls (double-tap before the UI disables send) both passed the
    // entry check while _lastSendAt was only stamped after the response.
    _lastSendAt = DateTime.now();

    final Uri uri = Uri.parse('$assistantBaseUrl/assistant/chat');
    final HttpClient client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 10);
    try {
      // Caller-supplied history is capped too — the 12-turn limit must
      // hold for the request payload, not just the internal session list.
      final List<AssistantTurn> cappedHistory = history.length > _historyCap
          ? history.sublist(history.length - _historyCap)
          : history;
      // Server budget: 20 s upstream (x2 only on a model-name fallback)
      // + overhead. 45 s covers request, response headers AND body
      // decode — a stalled body must not hang the UI forever.
      return await _sendAndDecode(
        client,
        uri,
        text,
        language,
        cappedHistory,
        personal,
      ).timeout(
        const Duration(seconds: 45),
        // A stalled SERVER is a timeout, not "offline" — the UI showed
        // "No connection" for what was actually a slow upstream.
        onTimeout: () => throw const AssistantTimeoutException(),
      );
    } on SocketException {
      throw const AssistantOfflineException();
    } on HttpException {
      throw const AssistantOfflineException();
    } on TimeoutException {
      throw const AssistantTimeoutException();
    } on AssistantException {
      rethrow;
    } catch (_) {
      // JSON decode failures and anything else map to a generic error —
      // the raw upstream body is never shown.
      throw const AssistantUpstreamException();
    } finally {
      client.close();
    }
  }

  /// Performs the HTTP round-trip (request + headers + full body decode)
  /// and maps the response. Called inside [chat]'s single 45 s timeout.
  static Future<AssistantReply> _sendAndDecode(
    HttpClient client,
    Uri uri,
    String text,
    String language,
    List<AssistantTurn> history,
    Map<String, Object?>? personal,
  ) async {
    final HttpClientRequest req = await client.postUrl(uri);
    req.headers.contentType = ContentType.json;
    if (assistantApiKey.isNotEmpty) {
      req.headers.set('x-assistant-key', assistantApiKey);
    }
    req.write(jsonEncode(<String, dynamic>{
      'message': text,
      'language': language == 'ar' ? 'ar' : 'en',
      'history': history
          .map((AssistantTurn t) => <String, String>{
                'role': t.isUser ? 'user' : 'assistant',
                'content': t.text,
              })
          .toList(growable: false),
      if (personal != null && personal.isNotEmpty) 'personal': personal,
    }));
    final HttpClientResponse res = await req.close();
    final String body = await utf8.decodeStream(res);
    // Cooldown applies to EVERY completed call, not just successes — a
    // 429/quota failure is exactly when the client must not immediately
    // re-fire and keep burning upstream quota.
    _lastSendAt = DateTime.now();
    final Map<String, dynamic> json =
        body.isEmpty ? <String, dynamic>{} : jsonDecode(body) as Map<String, dynamic>;

    switch (res.statusCode) {
      case 200:
        final String? reply = json['reply'] as String?;
        if (reply == null || reply.trim().isEmpty) {
          throw const AssistantUpstreamException();
        }
        _remember(AssistantTurn(isUser: true, text: text));
        _remember(AssistantTurn(isUser: false, text: reply.trim()));
        return AssistantReply(
          text: reply.trim(),
          source: json['source'] == 'kb' ? 'kb' : 'ai',
          topic: json['topic'] as String?,
        );
      case 503:
        throw const AssistantNotConfiguredException();
      case 429:
        // The server distinguishes its own per-IP rate limit
        // ('rate_limited') from exhausted upstream quota ('quota').
        if (json['error'] == 'rate_limited') {
          throw const AssistantRateLimitedException();
        }
        throw const AssistantQuotaException();
      case 504:
        throw const AssistantTimeoutException();
      default:
        throw const AssistantUpstreamException();
    }
  }

  static void _remember(AssistantTurn turn) {
    _history.add(turn);
    while (_history.length > _historyCap) {
      _history.removeAt(0);
    }
  }
}
