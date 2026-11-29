import 'package:flutter/material.dart';

import '../models/directory_listing_model.dart';

/// Directory data for the Ambulance and Blood Donate Organization screens.
///
/// Egypt only. Entries are grouped per governorate from
/// [profileGovernorates] (the single governorate catalogue). Phone numbers
/// are real public service lines only:
///   * 123 — national ambulance / medical emergency line
///   * 137 — Egyptian Red Crescent Society call centre
/// Ministry of Health blood-bank entries carry no phone (no reliable
/// public number is published per bank) — their action opens chat.
class DirectoryService {
  DirectoryService._();

  static const IconData _hospitalIcon = Icons.local_hospital_outlined;
  static const IconData _locationIcon = Icons.location_on_outlined;
  static const IconData _phoneIcon = Icons.phone_outlined;

  /// National public service numbers (real, published).
  static const String kAmbulanceNumber = '123';
  static const String kRedCrescentNumber = '137';

  /// Governorate metadata: capital-area coordinates used for the map
  /// action. Approximate governorate centroids — good enough to drop a
  /// pin inside the right governorate.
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
    (gov: 'New Valley', lat: 27.1808, lng: 30.7503),
    (gov: 'Matrouh', lat: 31.3546, lng: 27.2372),
    (gov: 'North Sinai', lat: 31.1300, lng: 33.8000),
    (gov: 'South Sinai', lat: 28.2356, lng: 34.6219),
  ];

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

  /// Per-governorate ambulance entries: the national ambulance service
  /// line (123) reachable from every governorate.
  static List<DirectoryListingModel> _ambulancesForGov(
    ({String gov, double lat, double lng}) g,
    int index,
  ) {
    return <DirectoryListingModel>[
      DirectoryListingModel(
        title: 'Ambulance services — ${g.gov}',
        imageAsset: _ambulanceAssets[index % _ambulanceAssets.length],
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
    ];
  }

  /// Per-governorate organization entries: the Ministry of Health blood
  /// bank for the governorate plus the Egyptian Red Crescent chapter
  /// (call centre 137).
  static List<DirectoryListingModel> _organizationsForGov(
    ({String gov, double lat, double lng}) g,
    int index,
  ) {
    return <DirectoryListingModel>[
      DirectoryListingModel(
        title: 'Ministry of Health Blood Bank — ${g.gov}',
        imageAsset: _orgAssets[index % _orgAssets.length],
        firstRowIcon: _locationIcon,
        firstRowText: 'MoH blood bank, ${g.gov} Governorate',
        secondRowIcon: _phoneIcon,
        secondRowText: 'Blood donation & requests',
        actionLabel: 'Chat Now',
        governorate: g.gov,
        latitude: g.lat,
        longitude: g.lng,
      ),
      DirectoryListingModel(
        title: 'Egyptian Red Crescent — ${g.gov}',
        imageAsset: _orgAssets[(index + 1) % _orgAssets.length],
        firstRowIcon: _locationIcon,
        firstRowText: 'Red Crescent chapter, ${g.gov} Governorate',
        secondRowIcon: _phoneIcon,
        secondRowText: kRedCrescentNumber,
        actionLabel: 'Chat Now',
        phone: kRedCrescentNumber,
        governorate: g.gov,
        latitude: g.lat,
        longitude: g.lng,
      ),
    ];
  }

  static Iterable<({String gov, double lat, double lng})> get _allGovs =>
      _governorates;

  /// Ambulance entries for [governorate]; null/empty returns all.
  static List<DirectoryListingModel> ambulancesFor(String? governorate) {
    final List<DirectoryListingModel> out = <DirectoryListingModel>[];
    var i = 0;
    for (final g in _allGovs) {
      if (governorate != null &&
          governorate.isNotEmpty &&
          g.gov != governorate) {
        continue;
      }
      out.addAll(_ambulancesForGov(g, i));
      i++;
    }
    return out;
  }

  /// Organization entries for [governorate]; null/empty returns all.
  static List<DirectoryListingModel> organizationsFor(String? governorate) {
    final List<DirectoryListingModel> out = <DirectoryListingModel>[];
    var i = 0;
    for (final g in _allGovs) {
      if (governorate != null &&
          governorate.isNotEmpty &&
          g.gov != governorate) {
        continue;
      }
      out.addAll(_organizationsForGov(g, i));
      i++;
    }
    return out;
  }

  /// Governorate name for a listing (used by the map fallback search).
  static String? governorateOf(DirectoryListingModel item) => item.governorate;
}
