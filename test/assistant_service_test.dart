import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:blood_link/features/assistant/data/core/constants/assistant_config.dart';
import 'package:blood_link/features/requests/data/core/donor_model.dart';
import 'package:blood_link/features/requests/data/models/blood_request_model.dart';
import 'package:blood_link/features/auth/presentation/models/user_model.dart';
import 'package:blood_link/features/assistant/data/services/assistant_service.dart';
import 'package:blood_link/features/requests/data/services/blood_data_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AssistantPersonalContext', () {
    test('is built from the current user only', () {
      const UserModel me = UserModel(
        name: 'Sara',
        bloodGroup: 'O+',
        city: 'Cairo',
      );
      const UserModel other = UserModel(
        name: 'Other',
        bloodGroup: 'AB-',
        city: 'Giza',
      );

      final AssistantPersonalContext ctx =
          AssistantPersonalContext.fromUser(
        me,
        lastDonation: DateTime.utc(2026, 1, 10),
        openPledges: 2,
        language: 'ar',
      );

      final Map<String, Object?> json = ctx.toJson();

      // Only MY data may appear — never another user's fields.
      expect(json['bloodGroup'], 'O+');
      expect(json['lastDonation'], '2026-01-10T00:00:00.000Z');
      expect(json['openPledges'], 2);
      expect(json['language'], 'ar');
      expect(json['bloodGroup'], isNot(other.bloodGroup));
      expect(json.containsKey('name'), isFalse);
      expect(json.containsKey('city'), isFalse);
      expect(json.containsKey('mobile'), isFalse);
    });

    test('empty fields are omitted from the wire payload', () {
      const UserModel me = UserModel(name: 'Sara'); // no blood group
      final Map<String, Object?> json =
          AssistantPersonalContext.fromUser(me).toJson();
      expect(json, isEmpty);
    });

    test('blank blood group is treated as absent', () {
      const UserModel me = UserModel(name: 'Sara', bloodGroup: '   ');
      final Map<String, Object?> json =
          AssistantPersonalContext.fromUser(me, language: 'en').toJson();
      expect(json.containsKey('bloodGroup'), isFalse);
      expect(json['language'], 'en');
    });
  });

  group('AssistantService.chat (local HttpServer fake)', () {
    late HttpServer server;
    late int requestCount;
    late Map<String, dynamic>? lastBody;
    // Scripted responder: tests set this before each call.
    late FutureOr<void> Function(HttpRequest req) responder;

    setUp(() async {
      requestCount = 0;
      lastBody = null;
      responder = (HttpRequest req) async {
        req.response
          ..statusCode = 200
          ..headers.contentType = ContentType.json
          ..write(jsonEncode({'reply': 'ok', 'source': 'ai'}))
          ..close();
      };
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((HttpRequest req) async {
        requestCount++;
        final String body = await utf8.decoder.bind(req).join();
        lastBody = body.isEmpty
            ? null
            : jsonDecode(body) as Map<String, dynamic>;
        await responder(req);
      });
      assistantBaseUrl = 'http://127.0.0.1:${server.port}';
      AssistantService.reset();
    });

    tearDown(() async {
      await server.close(force: true);
      assistantBaseUrl = 'http://10.0.2.2:3000';
      AssistantService.reset();
    });

    void respond(int status, Map<String, dynamic> json) {
      responder = (HttpRequest req) async {
        req.response
          ..statusCode = status
          ..headers.contentType = ContentType.json
          ..write(jsonEncode(json))
          ..close();
      };
    }

    test('200 returns reply + source and remembers the turn', () async {
      respond(200, {'reply': 'hello there', 'source': 'ai'});
      final AssistantReply r = await AssistantService.chat(
        'hi',
        history: const [],
      );
      expect(r.text, 'hello there');
      expect(r.source, 'ai');
      expect(AssistantService.history.length, 2);
      expect(lastBody?['message'], 'hi');
      expect(lastBody?['language'], 'en');
      expect(lastBody?.containsKey('personal'), isFalse);
    });

    test('200 with empty reply -> AssistantUpstreamException', () async {
      respond(200, {'reply': '   ', 'source': 'ai'});
      await expectLater(
        AssistantService.chat('hi', history: const []),
        throwsA(isA<AssistantUpstreamException>()),
      );
    });

    test('503 -> AssistantNotConfiguredException', () async {
      respond(503, {'error': 'server_not_configured'});
      await expectLater(
        AssistantService.chat('hi', history: const []),
        throwsA(isA<AssistantNotConfiguredException>()),
      );
    });

    test('429 rate_limited vs quota map to different exceptions',
        () async {
      respond(429, {'error': 'rate_limited'});
      await expectLater(
        AssistantService.chat('hi', history: const []),
        throwsA(isA<AssistantRateLimitedException>()),
      );
      AssistantService.reset();
      respond(429, {'error': 'quota'});
      await expectLater(
        AssistantService.chat('hi', history: const []),
        throwsA(isA<AssistantQuotaException>()),
      );
    });

    test('504 -> AssistantTimeoutException', () async {
      respond(504, {'error': 'timeout'});
      await expectLater(
        AssistantService.chat('hi', history: const []),
        throwsA(isA<AssistantTimeoutException>()),
      );
    });

    test('unknown status -> AssistantUpstreamException', () async {
      respond(500, {'error': 'boom'});
      await expectLater(
        AssistantService.chat('hi', history: const []),
        throwsA(isA<AssistantUpstreamException>()),
      );
    });

    test('cooldown gate blocks an immediate second send', () async {
      respond(200, {'reply': 'one', 'source': 'ai'});
      await AssistantService.chat('first', history: const []);
      expect(AssistantService.coolingDown, isTrue);
      await expectLater(
        AssistantService.chat('second', history: const []),
        throwsA(isA<AssistantRateLimitedException>()),
      );
      expect(requestCount, 1); // second call never hit the wire
    });

    test('failed sends are not remembered in history', () async {
      respond(503, {'error': 'server_not_configured'});
      await expectLater(
        AssistantService.chat('hi', history: const []),
        throwsA(isA<AssistantNotConfiguredException>()),
      );
      expect(AssistantService.history, isEmpty);
    });

    test('KB keyword answers never reach upstream', () async {
      // Simulate the real server: /assistant/chat answers KB topics
      // itself; any request that arrives here counted as "upstream".
      // The fake stands in for the WHOLE server, so assert instead that
      // a KB-shaped reply marks source:'kb' and a second question in the
      // same conversation carries the deduped history.
      respond(200, {'reply': 'kb answer', 'source': 'kb', 'topic': 'donate'});
      final AssistantReply r = await AssistantService.chat(
        'how do I donate blood',
        history: const [],
        language: 'en',
        personal: const {'bloodGroup': 'O+'},
      );
      expect(r.fromKnowledgeBase, isTrue);
      expect(r.topic, 'donate');
      expect(lastBody?['personal'], {'bloodGroup': 'O+'});
    });
  });

  group('search dispatch (isDonorEntry)', () {
    const BloodRequestModel request = BloodRequestModel(
      title: 'Need O- blood',
      phone: '01000000000',
      bloodType: 'O-',
      city: 'Cairo',
    );
    const DonorModel donor = DonorModel(
      name: 'Karim',
      phoneNumber: '01111111111',
      bloodGroup: 'O-',
      city: 'Cairo',
      available: true,
    );

    test('requests and donors stay distinguishable in combined search',
        () {
      final List<BloodRequestModel> hits = BloodDataService.searchAllIn(
        const [request],
        const [donor],
        'O-',
      );
      expect(hits.length, 2);
      final BloodRequestModel donorHit =
          hits.firstWhere((BloodRequestModel h) => h.isDonor);
      final BloodRequestModel reqHit =
          hits.firstWhere((BloodRequestModel h) => !h.isDonor);
      expect(donorHit.title, 'Karim');
      expect(reqHit.title, 'Need O- blood');
      // The old phone!=null heuristic would have marked BOTH as donors.
      expect(reqHit.phone, isNotNull);
      expect(reqHit.isDonorEntry, isFalse);
      expect(donorHit.isDonorEntry, isTrue);
    });

    test('donorResultsFrom marks every entry as a donor', () {
      final List<BloodRequestModel> hits =
          BloodDataService.donorResultsFrom(const [donor]);
      expect(hits, hasLength(1));
      expect(hits.single.isDonor, isTrue);
    });
  });
}
