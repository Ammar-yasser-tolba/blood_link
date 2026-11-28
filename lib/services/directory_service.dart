import 'package:flutter/material.dart';

import '../models/directory_listing_model.dart';

/// Demo directory data for the Ambulance (33) and Blood Donate
/// Organization (32) screens — Egyptian hospitals, blood banks and
/// ambulance services.
class DirectoryService {
  DirectoryService._();

  static const IconData _hospitalIcon = Icons.local_hospital_outlined;
  static const IconData _locationIcon = Icons.location_on_outlined;
  static const IconData _phoneIcon = Icons.phone_outlined;

  static const List<DirectoryListingModel> ambulances =
      <DirectoryListingModel>[
    DirectoryListingModel(
      title: 'City Ambulance — Cairo',
      imageAsset: 'assets/images/Icons/ambulance_1.png',
      firstRowIcon: _hospitalIcon,
      firstRowText: 'Kasr El Aini Hospital',
      secondRowIcon: _locationIcon,
      secondRowText: 'El-Gomhoreya St, Cairo',
      actionLabel: 'Call Now',
      phone: '+201001112233',
    ),
    DirectoryListingModel(
      title: 'Rapid Ambulance — Alexandria',
      imageAsset: 'assets/images/Icons/ambulance_2.png',
      firstRowIcon: _hospitalIcon,
      firstRowText: 'El Shatby Emergency Hospital',
      secondRowIcon: _locationIcon,
      secondRowText: 'El Shatby, Alexandria',
      actionLabel: 'Call Now',
      phone: '+201009998877',
    ),
    DirectoryListingModel(
      title: 'Delta Ambulance — Mansoura',
      imageAsset: 'assets/images/Icons/ambulance_3.png',
      firstRowIcon: _hospitalIcon,
      firstRowText: 'Mansoura University Hospital',
      secondRowIcon: _locationIcon,
      secondRowText: 'El-Gomhoreya St, Mansoura',
      actionLabel: 'Call Now',
      phone: '+201005556677',
    ),
  ];

  static const List<DirectoryListingModel> organizations =
      <DirectoryListingModel>[
    DirectoryListingModel(
      title: 'Cairo Blood Bank',
      imageAsset: 'assets/images/Icons/org_1.png',
      firstRowIcon: _locationIcon,
      firstRowText: '15 Ramses St, Cairo',
      secondRowIcon: _phoneIcon,
      secondRowText: '+201001234500',
      actionLabel: 'Chat Now',
      phone: '+201001234500',
    ),
    DirectoryListingModel(
      title: 'Alexandria Red Crescent',
      imageAsset: 'assets/images/Icons/org_2.png',
      firstRowIcon: _locationIcon,
      firstRowText: 'Moharrem Bey, Alexandria',
      secondRowIcon: _phoneIcon,
      secondRowText: '+201001234501',
      actionLabel: 'Chat Now',
      phone: '+201001234501',
    ),
    DirectoryListingModel(
      title: 'Upper Egypt Blood Center',
      imageAsset: 'assets/images/Icons/org_3.png',
      firstRowIcon: _locationIcon,
      firstRowText: 'Tahrir St, Aswan',
      secondRowIcon: _phoneIcon,
      secondRowText: '+201001234502',
      actionLabel: 'Chat Now',
      phone: '+201001234502',
    ),
  ];
}
