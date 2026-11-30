import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../core/constants/assistant_config.dart';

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
  /// failure so the user can retry cleanly.
  static Future<String> chat(
    String message, {
    required List<AssistantTurn> history,
  }) async {
    if (coolingDown) throw const AssistantRateLimitedException();
    final String text = message.trim();
    if (text.isEmpty) throw const AssistantUpstreamException();

    final Uri uri = Uri.parse('$assistantBaseUrl/assistant/chat');
    final HttpClient client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 10);
    try {
      final HttpClientRequest req = await client.postUrl(uri);
      req.headers.contentType = ContentType.json;
      req.write(jsonEncode(<String, dynamic>{
        'message': text,
        'language': 'auto',
        'history': history
            .map((AssistantTurn t) => <String, String>{
                  'role': t.isUser ? 'user' : 'assistant',
                  'content': t.text,
                })
            .toList(growable: false),
      }));
      final HttpClientResponse res = await req.close().timeout(
            const Duration(seconds: 25),
            onTimeout: () => throw const AssistantOfflineException(),
          );
      final String body = await utf8.decodeStream(res);
      final Map<String, dynamic> json =
          body.isEmpty ? <String, dynamic>{} : jsonDecode(body) as Map<String, dynamic>;

      switch (res.statusCode) {
        case 200:
          final String? reply = json['reply'] as String?;
          if (reply == null || reply.trim().isEmpty) {
            throw const AssistantUpstreamException();
          }
          _lastSendAt = DateTime.now();
          _remember(AssistantTurn(isUser: true, text: text));
          _remember(AssistantTurn(isUser: false, text: reply.trim()));
          return reply.trim();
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
          throw const AssistantOfflineException();
        default:
          throw const AssistantUpstreamException();
      }
    } on SocketException {
      throw const AssistantOfflineException();
    } on HttpException {
      throw const AssistantOfflineException();
    } on TimeoutException {
      throw const AssistantOfflineException();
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

  static void _remember(AssistantTurn turn) {
    _history.add(turn);
    while (_history.length > _historyCap) {
      _history.removeAt(0);
    }
  }
}
