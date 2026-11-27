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

/// Blood donor list reached from the Home / search flow.
///
/// UI only in this phase: the sample donors are static and every action keeps
/// an empty callback so the later backend task can attach the real data.
class BloodDonorScreen extends StatelessWidget {
  const BloodDonorScreen({super.key});

  List<DonorModel> get _donors => BloodDataService.donors;
  String get _city => AppPrefs.city ?? 'Dhaka';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            const AuthTopBar(
              title: 'Blood Donar',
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
                  ListView.separated(
                    padding: const EdgeInsets.fromLTRB(
                      AppSizes.pagePadding,
                      0,
                      AppSizes.pagePadding,
                      AppSizes.bloodDonorListBottomPadding,
                    ),
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    itemCount: _donors.length,
                    separatorBuilder: (_, _) => const SizedBox(
                      height: AppSizes.bloodDonorCardGap,
                    ),
                    itemBuilder: (context, index) {
                      return BloodDonorCard(
                        donor: _donors[index],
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
                        label: 'B+ Blood',
                        onTap: () {},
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
