import 'package:flutter/material.dart';

import '../models/directory_listing_model.dart';

/// Mock data for the Ambulance (33) and Blood Donate Organization (32)
/// directory screens.
class DirectoryService {
  DirectoryService._();

  static const IconData _hospitalIcon = Icons.local_hospital_outlined;
  static const IconData _locationIcon = Icons.location_on_outlined;
  static const IconData _phoneIcon = Icons.phone_outlined;

  static const List<DirectoryListingModel> ambulances =
      <DirectoryListingModel>[
    DirectoryListingModel(
      title: 'Ambulance name',
      imageAsset: 'assets/images/Icons/ambulance_1.png',
      firstRowIcon: _hospitalIcon,
      firstRowText: 'Hospital name',
      secondRowIcon: _locationIcon,
      secondRowText: '2118 Thornridge Cir. Syracuse.',
      actionLabel: 'Call Now',
    ),
    DirectoryListingModel(
      title: 'Ambulance name',
      imageAsset: 'assets/images/Icons/ambulance_2.png',
      firstRowIcon: _hospitalIcon,
      firstRowText: 'Hospital name',
      secondRowIcon: _locationIcon,
      secondRowText: '2464 Royal Ln. Mesa, New Jersey.',
      actionLabel: 'Call Now',
    ),
    DirectoryListingModel(
      title: 'Ambulance name',
      imageAsset: 'assets/images/Icons/ambulance_3.png',
      firstRowIcon: _hospitalIcon,
      firstRowText: 'Hospital name',
      secondRowIcon: _locationIcon,
      secondRowText: '6391 Elgin St. Celina, Delaware 10299',
      actionLabel: 'Call Now',
    ),
  ];

  static const List<DirectoryListingModel> organizations =
      <DirectoryListingModel>[
    DirectoryListingModel(
      title: 'Organization name',
      imageAsset: 'assets/images/Icons/org_1.png',
      firstRowIcon: _locationIcon,
      firstRowText: '6391 Elgin St. Celina, Delaware 10299',
      secondRowIcon: _phoneIcon,
      secondRowText: '(406) 555-0120',
      actionLabel: 'Chat Now',
    ),
    DirectoryListingModel(
      title: 'Organization name',
      imageAsset: 'assets/images/Icons/org_2.png',
      firstRowIcon: _locationIcon,
      firstRowText: '2464 Royal Ln. Mesa, New Jersey',
      secondRowIcon: _phoneIcon,
      secondRowText: '(239) 555-0108',
      actionLabel: 'Chat Now',
    ),
    DirectoryListingModel(
      title: 'Organization name',
      imageAsset: 'assets/images/Icons/org_3.png',
      firstRowIcon: _locationIcon,
      firstRowText: '2464 Royal Ln. Mesa, New Jersey',
      secondRowIcon: _phoneIcon,
      secondRowText: '(219) 555-0114',
      actionLabel: 'Chat Now',
    ),
  ];
}
