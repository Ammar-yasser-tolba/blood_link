import 'package:flutter/material.dart';
import '../core/app_colors.dart';
import '../models/directory_listing_model.dart';
import '../navigation/app_navigator.dart';
import '../widgets/country_city_filter_row.dart';
import '../widgets/directory_listing_card.dart';
import 'chat_screen.dart';
import 'country_screen.dart';
import 'select_city_screen.dart';

class BloodDonateOrganizationScreen extends StatelessWidget {
  const BloodDonateOrganizationScreen({super.key});

  static const Color _dividerColor = Color(0xFFF4F4F7);

  static const List<DirectoryListingModel> _organizations = [
    DirectoryListingModel(
      title: 'Organization name',
      imageAsset: 'assets/images/Icons/org_1.png',
      firstRowIcon: Icons.location_on_outlined,
      firstRowText: '6391 Elgin St. Celina, Delaware 10299',
      secondRowIcon: Icons.phone_outlined,
      secondRowText: '(406) 555-0120',
      actionLabel: 'Chat Now',
    ),
    DirectoryListingModel(
      title: 'Organization name',
      imageAsset: 'assets/images/Icons/org_2.png',
      firstRowIcon: Icons.location_on_outlined,
      firstRowText: '2464 Royal Ln. Mesa, New Jersey',
      secondRowIcon: Icons.phone_outlined,
      secondRowText: '(239) 555-0108',
      actionLabel: 'Chat Now',
    ),
    DirectoryListingModel(
      title: 'Organization name',
      imageAsset: 'assets/images/Icons/org_3.png',
      firstRowIcon: Icons.location_on_outlined,
      firstRowText: '2464 Royal Ln. Mesa, New Jersey',
      secondRowIcon: Icons.phone_outlined,
      secondRowText: '(219) 555-0114',
      actionLabel: 'Chat Now',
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
                  for (int i = 0; i < _organizations.length; i++) ...[
                    // Flow: Chat Now -> Chat (36).
                    DirectoryListingCard(
                      item: _organizations[i],
                      onActionTap: () => AppNavigator.push(
                        context,
                        const ChatScreen(),
                      ),
                    ),
                    if (i < _organizations.length - 1)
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
              'Blood Donat Organization',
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
