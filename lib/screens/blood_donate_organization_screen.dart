import 'package:flutter/material.dart';
import '../core/app_colors.dart';
import '../models/directory_listing_model.dart';
import '../navigation/app_navigator.dart';
import '../services/app_prefs.dart';
import '../services/directory_service.dart';
import '../widgets/country_city_filter_row.dart';
import '../widgets/directory_listing_card.dart';
import 'chat_screen.dart';
import 'country_screen.dart';
import 'select_city_screen.dart';
import '../l10n/app_strings.dart';

class BloodDonateOrganizationScreen extends StatefulWidget {
  const BloodDonateOrganizationScreen({super.key});

  @override
  State<BloodDonateOrganizationScreen> createState() => _BloodDonateOrganizationScreenState();
}

class _BloodDonateOrganizationScreenState extends State<BloodDonateOrganizationScreen> {
  late String _country = AppPrefs.country ?? 'Egypt';
  late String _city = AppPrefs.city ?? 'Cairo';

  Future<void> _pickCountry() async {
    await AppNavigator.pushThemed(context, const CountryScreen());
    if (mounted) {
      setState(() => _country = AppPrefs.country ?? 'Egypt');
    }
  }

  Future<void> _pickCity() async {
    await AppNavigator.pushThemed(context, const SelectCityScreen());
    if (mounted) {
      setState(() => _city = AppPrefs.city ?? 'Cairo');
    }
  }

  static const Color _dividerColor = Color(0xFFF4F4F7);

  List<DirectoryListingModel> get _organizations =>
      DirectoryService.organizations;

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
                    country: _country,
                    city: _city,
                    onCountryTap: _pickCountry,
                    onCityTap: _pickCity,
                  ),
                  const SizedBox(height: 20),
                  for (int i = 0; i < _organizations.length; i++) ...[
                    // Flow: Chat Now -> Chat (36). Organizations have no
                    // user account, so the conversation uses a stable
                    // org_<index> participant id — messages persist and
                    // appear in the inbox like any other chat.
                    DirectoryListingCard(
                      item: _organizations[i],
                      onActionTap: () => AppNavigator.push(
                        context,
                        ChatScreen(
                          otherUserId: 'org_$i',
                          otherName: _organizations[i].title,
                        ),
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
          PositionedDirectional(
            start: 8,
            child: IconButton(
              icon: const Icon(
                Icons.arrow_back_ios_new,
                size: 20,
                color: AppColors.text,
              ),
              onPressed: () => Navigator.of(context).maybePop(),
            ),
          ),
          Center(
            child: Text(
              t(context, 'Blood Donat Organization'),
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
