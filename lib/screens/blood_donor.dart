import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_sizes.dart';
import '../core/donor_model.dart';
import '../navigation/app_navigator.dart';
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

  static const List<DonorModel> _donors = [
    DonorModel(
      name: 'Cameron Williamson',
      phoneNumber: '+88 01818 121212',
      bloodGroup: 'B+',
    ),
    DonorModel(
      name: 'Jenny Wilson',
      phoneNumber: '+88 01818 121212',
      bloodGroup: 'B+',
    ),
    DonorModel(
      name: 'Robert Fox',
      phoneNumber: '+88 01818 121212',
      bloodGroup: 'B+',
    ),
    DonorModel(
      name: 'Ronald Richards',
      phoneNumber: '+88 01818 121212',
      bloodGroup: 'B+',
    ),
    DonorModel(
      name: 'Dianne Russell',
      phoneNumber: '+88 01818 121212',
      bloodGroup: 'B+',
    ),
    DonorModel(
      name: 'Courtney Henry',
      phoneNumber: '+88 01818 121212',
      bloodGroup: 'B+',
    ),
    // Only "Arlene" is visible in the design; the surname is covered by the
    // floating filter chip.
    DonorModel(
      name: 'Arlene',
      phoneNumber: '+88 01818 121212',
      bloodGroup: 'B+',
    ),
    // Only the top edge of this card is visible in the design.
    DonorModel(
      name: 'Donor name',
      phoneNumber: '+88 01818 121212',
      bloodGroup: 'B+',
    ),
  ];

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
                place: 'Dhaka',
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
