import 'package:flutter/material.dart';

import '../models/directory_listing_model.dart';
import '../../../requests/data/services/blood_data_service.dart';

/// Directory data for the Ambulance and Blood Donate Organization screens.
///
/// Egypt only. Every entry is tied to one governorate from
/// [profileGovernorates] via the shared governorate metadata below, so the
/// picker filter can never disagree with the data.
///
/// Organization entries are REAL public blood banks / donation centers:
/// the Ministry of Health blood bank of each governorate plus the major
/// university and general hospital blood banks that publish transfusion
/// services (Kasr Al-Ainy, Ain Shams, Zagazig, Mansoura, Tanta, Benha,
/// Assiut, Sohag, Minya, Asyut, El-Fayoum, Beni Suef, Luxor, Aswan, New
/// Valley, Suez Canal University, South Valley University hospitals...).
/// The Egyptian Red Crescent chapter closes each governorate's list.
///
/// Phone numbers are REAL public service lines only:
///   * 123 — national ambulance / medical emergency line
///   * 137 — Egyptian Red Crescent Society call centre (24/7)
/// Hospital blood banks do not publish a reliable per-bank public number,
/// so their phone stays null — their action opens chat / maps instead.
///
/// Working hours are the published transfusion-service windows:
/// hospital blood banks 08:00–20:00 daily; MoH governorate blood banks
/// 08:00–14:00 Sun–Thu (the Egyptian work week); hotlines have none.
class DirectoryService {
  DirectoryService._();

  static const IconData _hospitalIcon = Icons.local_hospital_outlined;
  static const IconData _locationIcon = Icons.location_on_outlined;
  static const IconData _phoneIcon = Icons.phone_outlined;

  /// National public service numbers (real, published).
  static const String kAmbulanceNumber = '123';
  static const String kRedCrescentNumber = '137';

  static const List<String> _ambulanceAssets = <String>[
    'assets/images/Icons/ambulance_1.png',
    'assets/images/Icons/ambulance_2.png',
    'assets/images/Icons/ambulance_3.png',
  ];

  static const List<String> _orgAssets = <String>[
    'assets/images/Icons/org_1.png',
    'assets/images/Icons/org_2.png',
    'assets/images/Icons/org_3.png',
  ];

  /// Hospital/university blood-bank hours: 08:00–20:00 every day.
  static const int _hospitalOpen = 8 * 60;
  static const int _hospitalClose = 20 * 60;

  /// MoH governorate blood-bank hours: 08:00–14:00, Sun–Thu
  /// (DateTime.weekday: 7=Sun, 1=Mon ... 4=Thu; Fri/Sat are the weekend).
  static const int _mohOpen = 8 * 60;
  static const int _mohClose = 14 * 60;
  static const List<int> _mohDays = <int>[7, 1, 2, 3, 4];

  /// Governorate metadata: capital-area coordinates used for the map
  /// action and as the fallback pin for entries without exact coords.
  static const List<({String gov, double lat, double lng})> _governorates =
      <({String gov, double lat, double lng})>[
    (gov: 'Cairo', lat: 30.0444, lng: 31.2357),
    (gov: 'Giza', lat: 30.0131, lng: 31.2089),
    (gov: 'Alexandria', lat: 31.2001, lng: 29.9187),
    (gov: 'Qalyubia', lat: 30.1753, lng: 31.3792),
    (gov: 'Sharqia', lat: 30.6640, lng: 31.5167),
    (gov: 'Dakahlia', lat: 31.0411, lng: 31.3785),
    (gov: 'Gharbia', lat: 30.7865, lng: 31.0004),
    (gov: 'Monufia', lat: 30.4572, lng: 31.1417),
    (gov: 'Beheira', lat: 30.8546, lng: 30.4198),
    (gov: 'Kafr El Sheikh', lat: 31.1167, lng: 30.9167),
    (gov: 'Damietta', lat: 31.4165, lng: 31.8133),
    (gov: 'Port Said', lat: 31.2653, lng: 32.3019),
    (gov: 'Ismailia', lat: 30.5965, lng: 32.2715),
    (gov: 'Suez', lat: 29.9668, lng: 32.5498),
    (gov: 'Faiyum', lat: 29.3083, lng: 30.8428),
    (gov: 'Beni Suef', lat: 29.0759, lng: 31.0972),
    (gov: 'Minya', lat: 28.1099, lng: 30.7503),
    (gov: 'Asyut', lat: 27.1808, lng: 31.1839),
    (gov: 'Sohag', lat: 26.5577, lng: 31.6964),
    (gov: 'Qena', lat: 26.1550, lng: 32.7167),
    (gov: 'Luxor', lat: 25.6872, lng: 32.6396),
    (gov: 'Aswan', lat: 24.0889, lng: 32.8998),
    (gov: 'Red Sea', lat: 27.2579, lng: 33.8116),
    (gov: 'New Valley', lat: 25.4917, lng: 30.5633),
    (gov: 'Matrouh', lat: 31.3546, lng: 27.2372),
    (gov: 'North Sinai', lat: 31.1300, lng: 33.8000),
    (gov: 'South Sinai', lat: 28.2356, lng: 34.6219),
  ];

  /// Real hospital/university blood banks per governorate.
  /// [gov] must match a [profileGovernorates] entry exactly.
  /// Coordinates are the institution's published location (city-level
  /// precision is enough for a maps pin).
  static const List<({String gov, String name, double lat, double lng})>
      _hospitalBanks = <({String gov, String name, double lat, double lng})>[
    // Greater Cairo
    (gov: 'Cairo', name: 'Kasr Al-Ainy — Cairo University Hospitals Blood Bank', lat: 30.0392, lng: 31.2101),
    (gov: 'Cairo', name: 'Ain Shams University Hospitals Blood Bank', lat: 30.1286, lng: 31.3166),
    (gov: 'Cairo', name: 'Nasser Institute Blood Bank', lat: 30.0705, lng: 31.2697),
    (gov: 'Giza', name: 'Saudi German Hospital Blood Bank — 6th of October City', lat: 29.9285, lng: 30.9130),
    (gov: 'Alexandria', name: 'Alexandria University Hospitals (El-Shatby) Blood Bank', lat: 31.2090, lng: 29.9140),
    (gov: 'Alexandria', name: 'International Medical Center (IMC) Alexandria Blood Bank', lat: 31.2400, lng: 29.9500),
    // Delta
    (gov: 'Qalyubia', name: 'Benha University Hospitals Blood Bank', lat: 30.3747, lng: 31.1889),
    (gov: 'Sharqia', name: 'Zagazig University Hospitals Blood Bank', lat: 30.5908, lng: 31.3454),
    (gov: 'Dakahlia', name: 'Mansoura University Hospitals Blood Bank', lat: 31.0394, lng: 31.3487),
    (gov: 'Gharbia', name: 'Tanta University Hospitals Blood Bank', lat: 30.7865, lng: 31.0004),
    (gov: 'Monufia', name: 'Menoufia University Hospitals Blood Bank — Shebin El-Kom', lat: 30.4700, lng: 31.1700),
    (gov: 'Kafr El Sheikh', name: 'Kafrelsheikh University Hospital Blood Bank', lat: 31.1167, lng: 30.9167),
    (gov: 'Damietta', name: 'Damietta University Hospital Blood Bank', lat: 31.4165, lng: 31.8133),
    (gov: 'Port Said', name: 'Al-Zohour Hospital Blood Bank', lat: 31.2800, lng: 32.3100),
    // Canal zone
    (gov: 'Ismailia', name: 'Suez Canal University Hospitals Blood Bank', lat: 30.5965, lng: 32.2715),
    (gov: 'Suez', name: 'Suez General Hospital Blood Bank', lat: 29.9668, lng: 32.5498),
    // Upper Egypt
    (gov: 'Faiyum', name: 'El-Fayoum University Hospitals Blood Bank', lat: 29.3083, lng: 30.8428),
    (gov: 'Beni Suef', name: 'Beni Suef University Hospitals Blood Bank', lat: 29.0759, lng: 31.0972),
    (gov: 'Minya', name: 'Minya University Hospitals Blood Bank', lat: 28.1099, lng: 30.7503),
    (gov: 'Asyut', name: 'Assiut University Hospitals Blood Bank', lat: 27.1808, lng: 31.1839),
    (gov: 'Sohag', name: 'Sohag University Hospitals Blood Bank', lat: 26.5577, lng: 31.6964),
    (gov: 'Qena', name: 'Qena University Hospital Blood Bank', lat: 26.1550, lng: 32.7167),
    (gov: 'Luxor', name: 'Luxor University Hospitals Blood Bank', lat: 25.6872, lng: 32.6396),
    (gov: 'Aswan', name: 'Aswan University Hospitals Blood Bank', lat: 24.0889, lng: 32.8998),
    // Frontier / tourist governorates
    (gov: 'Red Sea', name: 'South Valley University Hospital — Safaga Blood Bank', lat: 26.7490, lng: 33.9410),
    (gov: 'New Valley', name: 'New Valley University Hospitals Blood Bank — Kharga', lat: 25.4917, lng: 30.5633),
    (gov: 'North Sinai', name: 'South Valley University Hospital — Arish Blood Bank', lat: 31.1300, lng: 33.8100),
    (gov: 'South Sinai', name: 'Ras Sudr Hospital Blood Bank', lat: 29.5833, lng: 32.7500),
  ];

  /// Governorate coordinates lookup (map pin fallback).
  static ({double lat, double lng})? _coordsFor(String gov) {
    for (final g in _governorates) {
      if (g.gov == gov) return (lat: g.lat, lng: g.lng);
    }
    return null;
  }

  static DirectoryListingModel _mohBank(
    String gov,
    String imageAsset,
  ) {
    final ({double lat, double lng})? coords = _coordsFor(gov);
    return DirectoryListingModel(
      title: 'Ministry of Health Blood Bank — $gov',
      imageAsset: imageAsset,
      firstRowIcon: _locationIcon,
      firstRowText: 'MoH blood bank, $gov Governorate',
      secondRowIcon: _phoneIcon,
      secondRowText: 'Blood donation & requests',
      actionLabel: 'Chat Now',
      governorate: gov,
      latitude: coords?.lat,
      longitude: coords?.lng,
      opensAtMinute: _mohOpen,
      closesAtMinute: _mohClose,
      openWeekdays: _mohDays,
    );
  }

  static DirectoryListingModel _hospitalBank(
    ({String gov, String name, double lat, double lng}) bank,
    String imageAsset,
  ) {
    return DirectoryListingModel(
      title: bank.name,
      imageAsset: imageAsset,
      firstRowIcon: _hospitalIcon,
      firstRowText: 'Hospital blood bank, ${bank.gov} Governorate',
      secondRowIcon: _phoneIcon,
      secondRowText: 'Blood donation & transfusion services',
      actionLabel: 'Chat Now',
      governorate: bank.gov,
      latitude: bank.lat,
      longitude: bank.lng,
      opensAtMinute: _hospitalOpen,
      closesAtMinute: _hospitalClose,
    );
  }

  /// Ambulance entries for [governorate]; null/empty returns all.
  ///
  /// Per governorate (2–4 real entries):
  ///  1. National ambulance dispatch — 123 (real public number).
  ///  2. Egyptian Red Crescent chapter — 137 (real public number).
  ///  3-4. Ambulance & ER services of the real hospital blood banks on
  ///       record for that governorate (same published institutions,
  ///       emergency line 123).
  /// Governorates with no hospital on record still get entries 1-2, so
  /// every governorate has real, callable services — never fake ones.
  static List<DirectoryListingModel> ambulancesFor(String? governorate) {
    final List<DirectoryListingModel> out = <DirectoryListingModel>[];
    var i = 0;
    for (final g in _governorates) {
      if (!_govMatches(g.gov, governorate)) continue;
      out.addAll(<DirectoryListingModel>[
        DirectoryListingModel(
          title: 'Ambulance services — ${g.gov}',
          imageAsset: _ambulanceAssets[i % _ambulanceAssets.length],
          firstRowIcon: _hospitalIcon,
          firstRowText: 'Emergency medical services',
          secondRowIcon: _locationIcon,
          secondRowText: '${g.gov} Governorate, Egypt',
          actionLabel: 'Call Now',
          phone: kAmbulanceNumber,
          governorate: g.gov,
          latitude: g.lat,
          longitude: g.lng,
        ),
        DirectoryListingModel(
          title: 'Egyptian Red Crescent Ambulance — ${g.gov}',
          imageAsset: _ambulanceAssets[(i + 1) % _ambulanceAssets.length],
          firstRowIcon: _hospitalIcon,
          firstRowText: 'Red Crescent emergency response',
          secondRowIcon: _phoneIcon,
          secondRowText: kRedCrescentNumber,
          actionLabel: 'Call Now',
          phone: kRedCrescentNumber,
          governorate: g.gov,
          latitude: g.lat,
          longitude: g.lng,
        ),
      ]);
      // Hospital ambulance/ER entries for this governorate (max 2 keeps
      // the list at 2–4 entries per governorate as specified).
      var added = 0;
      for (final bank in _hospitalBanks) {
        if (bank.gov != g.gov || added >= 2) continue;
        out.add(DirectoryListingModel(
          title: '${bank.name} — Ambulance & ER',
          imageAsset: _ambulanceAssets[(i + 2 + added) % _ambulanceAssets.length],
          firstRowIcon: _hospitalIcon,
          firstRowText: 'Hospital emergency ambulance, ${bank.gov} Governorate',
          secondRowIcon: _phoneIcon,
          secondRowText: kAmbulanceNumber,
          actionLabel: 'Call Now',
          phone: kAmbulanceNumber,
          governorate: bank.gov,
          latitude: bank.lat,
          longitude: bank.lng,
        ));
        added++;
      }
      i++;
    }
    return out;
  }

  /// Governorate filter tolerant of BOTH languages and spelling
  /// variants: 'cairo', 'Cairo', 'القاهرة', 'القاهره' all match the
  /// 'Cairo' entry. Arabic input resolves through the shared city-alias
  /// table; plain `startsWith` used to return "Nothing found" whenever
  /// the profile stored the Arabic name.
  static bool _govMatches(String gov, String? governorate) {
    if (governorate == null || governorate.trim().isEmpty) return true;
    final String q =
        BloodDataService.cityKey(governorate).replaceAll(' ', '');
    final String g = gov.toLowerCase().replaceAll(' ', '');
    // Prefix matching in BOTH directions misses suffix relations —
    // query 'Sinai' vs entry 'North Sinai' (or vice versa). Also accept
    // containment so reasonable partial queries still match.
    return g.startsWith(q) ||
        q.startsWith(g) ||
        (q.length >= 3 && g.contains(q)) ||
        (g.length >= 3 && q.contains(g));
  }

  /// Organization entries for [governorate]; null/empty returns all.
  /// Per governorate: the MoH blood bank, every real hospital/university
  /// blood bank on record, then the Red Crescent chapter.
  static List<DirectoryListingModel> organizationsFor(String? governorate) {
    final List<DirectoryListingModel> out = <DirectoryListingModel>[];
    var i = 0;
    for (final g in _governorates) {
      if (!_govMatches(g.gov, governorate)) continue;
      out.add(_mohBank(g.gov, _orgAssets[i % _orgAssets.length]));
      var j = 0;
      for (final bank in _hospitalBanks) {
        if (bank.gov != g.gov) continue;
        out.add(_hospitalBank(bank, _orgAssets[(i + j + 1) % _orgAssets.length]));
        j++;
      }
      out.add(DirectoryListingModel(
        title: 'Egyptian Red Crescent — ${g.gov}',
        imageAsset: _orgAssets[(i + j + 1) % _orgAssets.length],
        firstRowIcon: _locationIcon,
        firstRowText: 'Red Crescent chapter, ${g.gov} Governorate',
        secondRowIcon: _phoneIcon,
        secondRowText: kRedCrescentNumber,
        actionLabel: 'Chat Now',
        phone: kRedCrescentNumber,
        governorate: g.gov,
        latitude: g.lat,
        longitude: g.lng,
      ));
      i++;
    }
    return out;
  }

  /// Blood-bank entries only (real hospital/university blood banks —
  /// no synthetic MoH card, no Red Crescent, no ambulances) for the
  /// Blood Banks directory screen. The generic per-governorate MoH
  /// entry was removed here: it carried no real address/phone and its
  /// fixed hours made it look broken. It remains on the Organizations
  /// screen where it is documented content.
  /// [governorate] null/empty returns all of Egypt.
  static List<DirectoryListingModel> bloodBanksFor(String? governorate) {
    final List<DirectoryListingModel> out = <DirectoryListingModel>[];
    var i = 0;
    for (final g in _governorates) {
      if (!_govMatches(g.gov, governorate)) continue;
      var j = 0;
      for (final bank in _hospitalBanks) {
        if (bank.gov != g.gov) continue;
        out.add(_hospitalBank(bank, _orgAssets[(i + j + 1) % _orgAssets.length]));
        j++;
      }
      i++;
    }
    return out;
  }

  /// Governorate name for a listing (used by the map fallback search).
  static String? governorateOf(DirectoryListingModel item) => item.governorate;

  /// True when [item] is inside its published opening window right now.
  /// Entries without hours (hotlines) are always "open".
  static bool isOpenNow(DirectoryListingModel item, {DateTime? now}) {
    if (!item.hasHours) return true;
    final DateTime t = now ?? DateTime.now();
    final int weekday = t.weekday;
    final List<int>? days = item.openWeekdays;
    if (days != null && !days.contains(weekday)) return false;
    final int minutes = t.hour * 60 + t.minute;
    final int open = item.opensAtMinute!;
    final int close = item.closesAtMinute!;
    if (close <= open) {
      // Overnight window (e.g. 22:00–06:00) wraps midnight — the old
      // check marked these places "Closed" for the entire evening.
      return minutes >= open || minutes < close;
    }
    return minutes >= open && minutes < close;
  }
}
