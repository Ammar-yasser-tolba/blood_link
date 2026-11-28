import 'package:flutter/material.dart';
import '../core/utils/phone_launcher.dart';

import '../core/theme/bl_colors.dart';
import '../models/directory_listing_model.dart';
import '../navigation/app_navigator.dart';
import '../services/app_prefs.dart';
import '../services/directory_service.dart';
import '../widgets/bl/bl_top_bar.dart';
import '../widgets/country_city_filter_row.dart';
import '../widgets/directory_listing_card.dart';
import 'country_screen.dart';
import 'select_city_screen.dart';
import '../l10n/app_strings.dart';

class AmbulanceScreen extends StatefulWidget {
  const AmbulanceScreen({super.key});

  @override
  State<AmbulanceScreen> createState() => _AmbulanceScreenState();
}

class _AmbulanceScreenState extends State<AmbulanceScreen> {
  late String _country = AppPrefs.country ?? 'Egypt';
  late String _city = AppPrefs.city ?? 'Cairo';

  Future<void> _pickCountry() async {
    await AppNavigator.push(context, const CountryScreen());
    if (mounted) {
      setState(() => _country = AppPrefs.country ?? 'Egypt');
    }
  }

  Future<void> _pickCity() async {
    await AppNavigator.push(context, const SelectCityScreen());
    if (mounted) {
      setState(() => _city = AppPrefs.city ?? 'Cairo');
    }
  }

  List<DirectoryListingModel> get _ambulances =>
      DirectoryService.ambulances;

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(
        child: Column(
          children: [
            BlTopBar(title: t(context, 'Ambulance')),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                children: [
                  // Flow: Country dropdown -> 47, City dropdown -> 48.
                  CountryCityFilterRow(
                    country: _country,
                    city: _city,
                    onCountryTap: _pickCountry,
                    onCityTap: _pickCity,
                  ),
                  const SizedBox(height: 20),
                  for (int i = 0; i < _ambulances.length; i++) ...[
                    // Call Now opens the phone dialer via url_launcher.
                    DirectoryListingCard(
                      item: _ambulances[i],
                      onActionTap: _ambulances[i].phone == null
                          ? null
                          : () => launchPhoneDialer(
                                context, _ambulances[i].phone!,
                              ),
                    ),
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
}
