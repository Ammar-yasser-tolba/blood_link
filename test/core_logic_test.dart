import 'dart:convert';
import 'dart:typed_data';

import 'package:blood_link/features/auth/data/core/app_validators.dart';
import 'package:blood_link/features/requests/data/core/donor_model.dart';
import 'package:blood_link/core/utils/audio_pipeline.dart';
import 'package:blood_link/core/utils/debouncer.dart';
import 'package:blood_link/features/requests/data/models/blood_request_model.dart';
import 'package:blood_link/features/requests/presentation/screens/my_donations_screen.dart';
import 'package:blood_link/features/requests/data/services/blood_data_service.dart';
import 'package:blood_link/features/requests/domain/widgets/donation_quiz_dialog.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppValidators', () {
    test('name requires non-empty', () {
      expect(AppValidators.name(null), 'Name is required');
      expect(AppValidators.name('   '), 'Name is required');
      expect(AppValidators.name('Sara'), isNull);
    });

    test('email validates shape', () {
      expect(AppValidators.email(null), 'Email is required');
      expect(AppValidators.email('a@b'), 'Enter a valid email address');
      expect(AppValidators.email('a b@c.com'),
          'Enter a valid email address');
      expect(AppValidators.email('user@example.com'), isNull);
    });

    test('mobile enforces 11 digits and 01 prefix', () {
      expect(AppValidators.mobile('0101234567'),
          'Enter a valid 11-digit mobile number');
      expect(AppValidators.mobile('02012345678'),
          'Enter a valid 11-digit mobile number');
      expect(AppValidators.mobile('01012345678'), isNull);
      expect(AppValidators.mobile('01234567890'), isNull);
    });

    test('password minimum 6', () {
      expect(AppValidators.password(null), 'Password is required');
      expect(AppValidators.password('12345'),
          'Password must be at least 6 characters');
      expect(AppValidators.password('123456'), isNull);
    });
  });

  group('BloodDataService.canDonate', () {
    test('universal donors and recipients', () {
      // O- can donate to everyone.
      for (final String recipient in BloodDataService.compatibilityGroups) {
        expect(BloodDataService.canDonate('O-', recipient), isTrue,
            reason: 'O- -> $recipient');
      }
      // AB+ can receive from everyone.
      for (final String donor in BloodDataService.bloodGroups) {
        expect(BloodDataService.canDonate(donor, 'AB+'), isTrue,
            reason: '$donor -> AB+');
      }
      // O- cannot receive from anyone but O-.
      expect(BloodDataService.canDonate('O+', 'O-'), isFalse);
      expect(BloodDataService.canDonate('A+', 'O-'), isFalse);
      expect(BloodDataService.canDonate('O-', 'O-'), isTrue);
      // Unknown groups fail safely.
      expect(BloodDataService.canDonate('X', 'O+'), isFalse);
      expect(BloodDataService.canDonate('O+', 'X'), isFalse);
    });
  });

  group('BloodDataService.normalizeArabic', () {
    test('folds hamza, alef variants, taa marbuta, alef maqsura', () {
      expect(BloodDataService.normalizeArabic('أحمد'),
          BloodDataService.normalizeArabic('احمد'));
      expect(BloodDataService.normalizeArabic('إسراء'),
          BloodDataService.normalizeArabic('اسراء'));
      expect(BloodDataService.normalizeArabic('مدرسة'),
          BloodDataService.normalizeArabic('مدرسه'));
      expect(BloodDataService.normalizeArabic('موسى'),
          BloodDataService.normalizeArabic('موسي'));
    });

    test('strips tatweel and diacritics', () {
      expect(BloodDataService.normalizeArabic('مــحــمــد'), 'محمد');
      expect(BloodDataService.normalizeArabic('مُحَمَّد'), 'محمد');
    });

    test('is case-insensitive and trims', () {
      expect(BloodDataService.normalizeArabic('  Cairo  '), 'cairo');
    });
  });

  group('BloodDataService.searchRequestsIn', () {
    final BloodRequestModel cairoReq = BloodRequestModel(
      title: 'Need blood for surgery',
      bloodType: 'O+',
      hospitalName: 'Kasr El Aini',
      city: 'Cairo',
      tags: const <String>['urgent'],
    );
    final BloodRequestModel gizaReq = BloodRequestModel(
      title: 'Child needs platelets',
      bloodType: 'A-',
      city: 'Giza',
    );
    final List<BloodRequestModel> all =
        <BloodRequestModel>[cairoReq, gizaReq];

    test('empty query returns everything', () {
      expect(BloodDataService.searchRequestsIn(all, ''), hasLength(2));
      expect(BloodDataService.searchRequestsIn(all, '   '), hasLength(2));
    });

    test('matches title, hospital, city and tags', () {
      expect(BloodDataService.searchRequestsIn(all, 'surgery'),
          hasLength(1));
      expect(BloodDataService.searchRequestsIn(all, 'kasr'), hasLength(1));
      expect(BloodDataService.searchRequestsIn(all, 'giza'), hasLength(1));
      expect(BloodDataService.searchRequestsIn(all, 'urgent'), hasLength(1));
      expect(BloodDataService.searchRequestsIn(all, 'zzz'), isEmpty);
    });

    test('blood group match is exact, not substring', () {
      // bloodType uses ==: 'b+' must not match an 'AB+' request even
      // though 'b+' is a substring of 'ab+'.
      final BloodRequestModel abPos = BloodRequestModel(
          title: 'Rare case', bloodType: 'AB+');
      final BloodRequestModel bPos =
          BloodRequestModel(title: 'Rare case', bloodType: 'B+');
      final List<BloodRequestModel> groups =
          <BloodRequestModel>[abPos, bPos];
      expect(BloodDataService.searchRequestsIn(groups, 'b+'),
          hasLength(1));
      expect(BloodDataService.searchRequestsIn(groups, 'b+').single.bloodType,
          'B+');
      expect(BloodDataService.searchRequestsIn(groups, 'ab+').single.bloodType,
          'AB+');
      expect(BloodDataService.searchRequestsIn(groups, 'b'), isEmpty);
      // Sanity on the shared fixture: 'o+' hits only the O+ request.
      expect(BloodDataService.searchRequestsIn(all, 'o+'), hasLength(1));
      expect(BloodDataService.searchRequestsIn(all, 'a-'), hasLength(1));
    });

    test('Arabic query matches via normalization + city alias', () {
      // 'القاهرة' is the Arabic alias of 'Cairo'.
      expect(BloodDataService.searchRequestsIn(all, 'القاهرة'),
          hasLength(1));
      // Alef/hamza variants still match.
      expect(BloodDataService.searchRequestsIn(all, 'القاهره'),
          hasLength(1));
    });
  });

  group('BloodDataService donor shapes', () {
    const DonorModel donor = DonorModel(
      id: 'd1',
      ownerId: 'u1',
      name: 'Karim Adel',
      phoneNumber: '01000000000',
      bloodGroup: 'B+',
      city: 'Giza',
    );

    test('donorSubject maps identity fields', () {
      final BloodRequestModel s = BloodDataService.donorSubject(donor);
      expect(s.title, 'Karim Adel');
      expect(s.ownerName, 'Karim Adel');
      expect(s.ownerId, 'u1');
      expect(s.bloodType, 'B+');
      expect(s.city, 'Giza');
      expect(s.phone, '01000000000');
    });

    test('donorResultsFrom filters available + group + governorate', () {
      const DonorModel unavailable = DonorModel(
        name: 'Gone',
        phoneNumber: '1',
        bloodGroup: 'B+',
        available: false,
      );
      const DonorModel cairoDonor = DonorModel(
        name: 'Cairo Donor',
        phoneNumber: '2',
        bloodGroup: 'O+',
        city: 'Cairo',
      );
      final List<DonorModel> donors =
          <DonorModel>[donor, unavailable, cairoDonor];

      // Unavailable donors never surface.
      expect(BloodDataService.donorResultsFrom(donors), hasLength(2));
      // Exact group + governorate scoping.
      expect(
          BloodDataService.donorResultsFrom(donors, bloodGroup: 'B+'),
          hasLength(1));
      expect(
          BloodDataService.donorResultsFrom(donors,
              governorate: 'giza'),
          hasLength(1));
      expect(
          BloodDataService.donorResultsFrom(donors,
              bloodGroup: 'B+', governorate: 'cairo'),
          isEmpty);
    });
  });

  group('DonationQuizDialog.isPassed', () {
    const Map<String, String> allSafe = <String, String>{
      'age18': 'yes',
      'weight': 'yes',
      'recentIllness': 'no',
      'medication': 'no',
      'donated90': 'no',
      'pregnancy': 'na',
    };

    test('all safe answers pass', () {
      expect(DonationQuizDialog.isPassed(allSafe), isTrue);
    });

    test('any missing answer fails', () {
      final Map<String, String> missing = Map<String, String>.of(allSafe)
        ..remove('weight');
      expect(DonationQuizDialog.isPassed(missing), isFalse);
    });

    test('any risk answer fails', () {
      for (final MapEntry<String, String> risk
          in const <MapEntry<String, String>>[
        MapEntry<String, String>('age18', 'no'),
        MapEntry<String, String>('weight', 'no'),
        MapEntry<String, String>('recentIllness', 'yes'),
        MapEntry<String, String>('medication', 'yes'),
        MapEntry<String, String>('donated90', 'yes'),
        MapEntry<String, String>('pregnancy', 'yes'),
      ]) {
        final Map<String, String> answers = Map<String, String>.of(allSafe)
          ..[risk.key] = risk.value;
        expect(DonationQuizDialog.isPassed(answers), isFalse,
            reason: '${risk.key}=${risk.value} must fail');
      }
    });

    test('empty map fails', () {
      expect(DonationQuizDialog.isPassed(const <String, String>{}),
          isFalse);
    });
  });

  group('Debouncer', () {
    test('run fires once after delay; rapid runs collapse', () async {
      final Debouncer d = Debouncer(delay: const Duration(milliseconds: 20));
      var count = 0;
      d.run(() => count++);
      d.run(() => count++);
      d.run(() => count++);
      await Future<void>.delayed(const Duration(milliseconds: 60));
      expect(count, 1);
      d.dispose();
    });

    test('cancel prevents pending action', () async {
      final Debouncer d = Debouncer(delay: const Duration(milliseconds: 20));
      var fired = false;
      d.run(() => fired = true);
      d.cancel();
      await Future<void>.delayed(const Duration(milliseconds: 60));
      expect(fired, isFalse);
      d.dispose();
    });
  });

  group('DonorModel.isAvailableAt', () {
    test('overnight window 20:00-02:00 wraps midnight', () {
      const DonorModel donor = DonorModel(
        name: 'N',
        phoneNumber: '1',
        bloodGroup: 'O+',
        availableFrom: '20:00',
        availableTo: '02:00',
      );
      // Inside window: 21:00 same day, 01:00 next day.
      expect(donor.isAvailableAt(DateTime(2026, 1, 1, 21)), isTrue);
      expect(donor.isAvailableAt(DateTime(2026, 1, 2, 1)), isTrue);
      // Outside window.
      expect(donor.isAvailableAt(DateTime(2026, 1, 1, 12)), isFalse);
      expect(donor.isAvailableAt(DateTime(2026, 1, 1, 3)), isFalse);
      // Boundaries are inclusive.
      expect(donor.isAvailableAt(DateTime(2026, 1, 1, 20)), isTrue);
      expect(donor.isAvailableAt(DateTime(2026, 1, 1, 2)), isTrue);
    });

    test('day restriction still applies', () {
      // 2026-01-05 is a Monday (weekday 1).
      const DonorModel monOnly = DonorModel(
        name: 'N',
        phoneNumber: '1',
        bloodGroup: 'O+',
        availableDays: <int>[1],
      );
      expect(monOnly.isAvailableAt(DateTime(2026, 1, 5, 12)), isTrue);
      expect(monOnly.isAvailableAt(DateTime(2026, 1, 6, 12)), isFalse);
    });

    test('no schedule means always available', () {
      const DonorModel any = DonorModel(
        name: 'N',
        phoneNumber: '1',
        bloodGroup: 'O+',
      );
      expect(any.isAvailableAt(DateTime(2026, 1, 1, 3)), isTrue);
    });
  });

  group('MyDonationsScreen.daysUntilEligible', () {
    test('90-day boundary', () {
      final DateTime now = DateTime.now();
      expect(MyDonationsScreen.daysUntilEligible(null), 0);
      // 89 days ago -> 1 day left.
      expect(
          MyDonationsScreen.daysUntilEligible(
              now.subtract(const Duration(days: 89))),
          1);
      // 90 days ago -> eligible now (0).
      expect(
          MyDonationsScreen.daysUntilEligible(
              now.subtract(const Duration(days: 90))),
          0);
      // 91 days ago -> still 0 (clamped).
      expect(
          MyDonationsScreen.daysUntilEligible(
              now.subtract(const Duration(days: 91))),
          0);
      // Future-dated donation: elapsed is negative so the raw result is
      // > 90 — the function only clamps the negative side, documented
      // behavior (a future timestamp is data corruption anyway).
      expect(
          MyDonationsScreen.daysUntilEligible(
              now.add(const Duration(days: 5))),
          greaterThan(90));
    });
  });

  group('AudioPipeline', () {
    test('formatDuration boundaries', () {
      expect(AudioPipeline.formatDuration(0), '0:00');
      // 59999ms rounds up to a full minute.
      expect(AudioPipeline.formatDuration(59999), '1:00');
      expect(AudioPipeline.formatDuration(60000), '1:00');
      expect(AudioPipeline.formatDuration(61000), '1:01');
      // Negative input clamps to zero — corrupt durations must not
      // render '-1:59'-style labels.
      expect(AudioPipeline.formatDuration(-1000), '0:00');
    });

    test('toBase64 -> decodeBytes roundtrip', () {
      final List<int> bytes = List<int>.generate(256, (i) => i % 256);
      final String stored = AudioPipeline.toBase64(
          Uint8List.fromList(bytes));
      expect(stored, startsWith('data:audio/mp4;base64,'));
      expect(AudioPipeline.decodeBytes(stored),
          Uint8List.fromList(bytes));
      // Raw base64 (no data: prefix) also decodes.
      expect(
          AudioPipeline.decodeBytes(
              base64Encode(Uint8List.fromList(bytes))),
          Uint8List.fromList(bytes));
    });

    test('decodeBytes rejects bad input', () {
      expect(AudioPipeline.decodeBytes(null), isNull);
      expect(AudioPipeline.decodeBytes(''), isNull);
      expect(AudioPipeline.decodeBytes('not base64 !!!'), isNull);
      // Oversized payload: over the hardLimitBytes*4/3 ceiling.
      final int cap =
          (AudioPipeline.hardLimitBytes * 4 / 3).ceil() + 1024;
      expect(AudioPipeline.decodeBytes('A' * (cap + 1)), isNull);
      // Exactly at the cap still decodes (padding tolerated by decoder
      // or rejected — either is fine, must not throw).
      expect(() => AudioPipeline.decodeBytes('A' * cap),
          returnsNormally);
    });
  });
}
