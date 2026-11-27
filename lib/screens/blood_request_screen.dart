import 'package:flutter/material.dart';

import '../core/app_sizes.dart';
import '../models/blood_request_model.dart';
import '../navigation/app_navigator.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/blood_donor_widgets.dart';
import '../widgets/search_widgets.dart';
import 'post_details_screen.dart';
import 'select_city_screen.dart';

/// Blood Request — request list with city / blood-group filter (flow 15).
///
/// Mirrors the Blood Donar list layout: place selector on top, request cards
/// in the middle and a floating blood-group filter chip at the bottom.
/// Tapping a card opens Post Details.
class BloodRequestScreen extends StatelessWidget {
  const BloodRequestScreen({super.key});

  static const String _city = 'Dhaka';

  static const List<BloodRequestModel> _requests = <BloodRequestModel>[
    BloodRequestModel(
      title: 'Emergency B+ Blood Needed',
      hospitalName: 'Hospital Name',
      date: '12 Feb 2022',
      city: 'Dhaka',
      bloodType: 'B+',
    ),
    BloodRequestModel(
      title: 'Blood Needed for oldman (B+)',
      hospitalName: 'Hospital Name',
      date: '12 Feb 2022',
      city: 'Dhaka',
      bloodType: 'B+',
    ),
    BloodRequestModel(
      title: 'Urgent O- Blood Request',
      hospitalName: 'Hospital Name',
      date: '10 Feb 2022',
      city: 'Cairo',
      bloodType: 'O-',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            const AuthTopBar(title: 'Blood Request'),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSizes.pagePadding,
                AppSizes.bloodDonorPlaceTopPadding,
                AppSizes.pagePadding,
                AppSizes.bloodDonorPlaceBottomPadding,
              ),
              child: DonorPlaceSelector(
                place: _city,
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
                    itemCount: _requests.length,
                    separatorBuilder: (_, _) => const SizedBox(
                      height: AppSizes.bloodDonorCardGap,
                    ),
                    itemBuilder: (context, index) {
                      final BloodRequestModel request = _requests[index];
                      return SearchRequestCard(
                        title: request.title,
                        hospital: request.hospitalName ?? '',
                        date: request.date ?? '',
                        onTap: () => AppNavigator.push(
                          context,
                          PostDetailsScreen(request: request),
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
