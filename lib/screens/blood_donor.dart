import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_sizes.dart';
import '../core/donor_model.dart';
import '../navigation/app_navigator.dart';
import '../services/app_prefs.dart';
import '../services/blood_data_service.dart';
import '../screens/profile_details.dart';
import '../screens/select_city_screen.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/blood_donor_widgets.dart';
import '../widgets/option_picker_screen.dart';
import '../l10n/app_strings.dart';

/// Blood donor list reached from the Home / search flow.
///
/// The floating filter chip opens the shared blood-group picker and filters
/// the donor list; the place selector opens Select City (48). Tapping a card
/// opens the User Profile screen.
class BloodDonorScreen extends StatefulWidget {
  const BloodDonorScreen({super.key});

  @override
  State<BloodDonorScreen> createState() => _BloodDonorScreenState();
}

class _BloodDonorScreenState extends State<BloodDonorScreen> {
  String _bloodGroup = 'B+';

  List<DonorModel> get _donors => BloodDataService.donors
      .where((DonorModel d) => d.bloodGroup == _bloodGroup)
      .toList(growable: false);
  String get _city => AppPrefs.city ?? 'Dhaka';

  void _pickBloodGroup() {
    AppNavigator.pushThemed(
      context,
      OptionPickerScreen(
        title: t(context, 'Blood Group'),
        options: BloodDataService.bloodGroups,
        confirmLabel: t(context, 'Select'),
        initialSelection: _bloodGroup,
        onConfirm: (String group) {
          setState(() => _bloodGroup = group);
          Navigator.of(context).maybePop();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final List<DonorModel> donors = _donors;
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            AuthTopBar(
              title: t(context, 'Blood Donar'),
              height: AppSizes.profileDetailsTopBarHeight,
              dividerHeight: 1,
              dividerColor: AppColors.divider,
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSizes.pagePadding,
                AppSizes.bloodDonorPlaceTopPadding,
                AppSizes.pagePadding,
                AppSizes.bloodDonorPlaceBottomPadding,
              ),
              child: DonorPlaceSelector(
                place: _city,
                // Flow: place selector -> Select City (48).
                onTap: () => AppNavigator.pushThemed(
                  context,
                  const SelectCityScreen(),
                ),
              ),
            ),
            Expanded(
              child: Stack(
                children: [
                  if (donors.isEmpty)
                    Center(child: Text(t(context, 'Sorry nothing found')))
                  else
                    ListView.separated(
                      padding: const EdgeInsets.fromLTRB(
                        AppSizes.pagePadding,
                        0,
                        AppSizes.pagePadding,
                        AppSizes.bloodDonorListBottomPadding,
                      ),
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      itemCount: donors.length,
                      separatorBuilder: (_, _) => const SizedBox(
                        height: AppSizes.bloodDonorCardGap,
                      ),
                      itemBuilder: (context, index) {
                        return BloodDonorCard(
                          donor: donors[index],
                          // Flow: donor card (19) -> User Profile (17).
                          onTap: () => AppNavigator.push(
                            context,
                            const ProfileDetailsScreen(),
                          ),
                        );
                      },
                    ),
                  Positioned(
                    left: AppSizes.pagePadding,
                    right: AppSizes.pagePadding,
                    bottom: AppSizes.bloodDonorFilterBottom,
                    child: Center(
                      child: BloodFilterChip(
                        label: '${t(context, _bloodGroup)} Blood',
                        onTap: _pickBloodGroup,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
