import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../../features/assistant/data/core/constants/assistant_config.dart';

/// Shared client for the authenticated backend endpoints on
/// `server/index.js` (`{assistantBaseUrl}/<path>`).
///
/// Every call sends the app's Firebase ID token as `Authorization:
/// Bearer` plus the shared `X-App-Key` secret — the same auth pattern
/// `/push`, `/pledge-count` and `/donor-aggregate` enforce. Used for the
/// writes Firestore rules cannot verify atomically (counter increments,
/// aggregate stamps), so a modified client cannot replay them.
///
/// Returns the decoded JSON body on HTTP 200, or null on transport
/// failure / non-200. Callers treat null as "not counted" and rely on
/// their repair paths (sweeps / idempotent retries).
Future<Map<String, dynamic>?> postAssistantApi(
  String path,
  Map<String, Object?> body,
) async {
  final User? user = FirebaseAuth.instance.currentUser;
  if (user == null) return null;
  String? idToken;
  try {
    idToken = await user.getIdToken();
  } catch (_) {
    return null;
  }
  if (idToken == null || idToken.isEmpty) return null;
  HttpClient? client;
  try {
    client = HttpClient();
    final HttpClientRequest req =
        await client.postUrl(Uri.parse('$assistantBaseUrl$path'));
    req.headers.set('Content-Type', 'application/json');
    req.headers.set('Authorization', 'Bearer $idToken');
    if (appApiKey.isNotEmpty) {
      req.headers.set('X-App-Key', appApiKey);
    }
    req.write(jsonEncode(body));
    final HttpClientResponse res = await req.close().timeout(
      const Duration(seconds: 10),
      onTimeout: () => throw TimeoutException('api timeout'),
    );
    // Timeout covers headers AND body — a stalled body must not hang
    // the caller (the 10s close() timeout alone leaves join() unbounded).
    final String text = await res
        .transform(utf8.decoder)
        .join()
        .timeout(const Duration(seconds: 10));
    if (res.statusCode != 200) {
      debugPrint('postAssistantApi $path HTTP ${res.statusCode}');
      return null;
    }
    try {
      final Object? decoded = jsonDecode(text);
      return decoded is Map<String, dynamic> ? decoded : <String, dynamic>{};
    } catch (_) {
      return <String, dynamic>{};
    }
  } catch (e) {
    debugPrint('postAssistantApi $path failed: $e');
    return null;
  } finally {
    client?.close(force: true);
  }
}
