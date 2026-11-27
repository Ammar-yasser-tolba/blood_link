import 'package:flutter/material.dart';
import '../core/app_colors.dart';
import '../models/directory_listing_model.dart';
import '../navigation/app_navigator.dart';
import '../widgets/country_city_filter_row.dart';
import '../widgets/directory_listing_card.dart';
import 'country_screen.dart';
import 'select_city_screen.dart';

class AmbulanceScreen extends StatelessWidget {
  const AmbulanceScreen({super.key});

  static const Color _dividerColor = Color(0xFFF4F4F7);

  static const List<DirectoryListingModel> _ambulances = [
    DirectoryListingModel(
      title: 'Ambulance name',
      imageAsset: 'assets/images/Icons/ambulance_1.png',
      firstRowIcon: Icons.local_hospital_outlined,
      firstRowText: 'Hospital name',
      secondRowIcon: Icons.location_on_outlined,
      secondRowText: '2118 Thornridge Cir. Syracuse.',
      actionLabel: 'Call Now',
    ),
    DirectoryListingModel(
      title: 'Ambulance name',
      imageAsset: 'assets/images/Icons/ambulance_2.png',
      firstRowIcon: Icons.local_hospital_outlined,
      firstRowText: 'Hospital name',
      secondRowIcon: Icons.location_on_outlined,
      secondRowText: '2464 Royal Ln. Mesa, New Jersey.',
      actionLabel: 'Call Now',
    ),
    DirectoryListingModel(
      title: 'Ambulance name',
      imageAsset: 'assets/images/Icons/ambulance_3.png',
      firstRowIcon: Icons.local_hospital_outlined,
      firstRowText: 'Hospital name',
      secondRowIcon: Icons.location_on_outlined,
      secondRowText: '6391 Elgin St. Celina, Delaware 10299',
      actionLabel: 'Call Now',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            _buildAppBar(context),
            const Divider(height: 1, thickness: 1, color: _dividerColor),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
                children: [
                  // Flow: Country dropdown -> 47, City dropdown -> 48.
                  CountryCityFilterRow(
                    country: 'Banglashesh',
                    city: 'Dhaka',
                    onCountryTap: () => AppNavigator.pushThemed(
                      context,
                      const CountryScreen(),
                    ),
                    onCityTap: () => AppNavigator.pushThemed(
                      context,
                      const SelectCityScreen(),
                    ),
                  ),
                  const SizedBox(height: 20),
                  for (int i = 0; i < _ambulances.length; i++) ...[
                    // Call Now opens the phone dialer (outside the app) —
                    // kept as a visible placeholder.
                    DirectoryListingCard(item: _ambulances[i]),
                    if (i < _ambulances.length - 1)
                      const SizedBox(height: 14),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAppBar(BuildContext context) {
    return SizedBox(
      height: 56,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            left: 8,
            child: IconButton(
              icon: const Icon(
                Icons.arrow_back_ios_new,
                size: 20,
                color: AppColors.text,
              ),
              onPressed: () => Navigator.of(context).maybePop(),
            ),
          ),
          const Center(
            child: Text(
              'Ambulance',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: AppColors.text,
                letterSpacing: -0.3,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
