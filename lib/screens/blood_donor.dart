import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_sizes.dart';
import '../core/donor_model.dart';
import '../navigation/app_navigator.dart';
import '../services/app_prefs.dart';
import '../services/blood_data_provider.dart';
import '../services/blood_data_service.dart';
import 'package:provider/provider.dart';
import '../screens/create_donor_blood_screen.dart';
import '../screens/profile_details.dart';
import '../screens/select_city_screen.dart';
import '../widgets/app_primary_button.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/blood_donor_widgets.dart';
import '../widgets/empty_state_view.dart';
import '../widgets/list_status_view.dart';
import '../widgets/option_picker_screen.dart';
import '../widgets/paged_list_view.dart';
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
  late String _city = AppPrefs.city ?? '';
  int _refreshKey = 0;

  List<DonorModel> _donors(BloodDataProvider data) => data.donors
      .where((DonorModel d) =>
          d.bloodGroup == _bloodGroup &&
          d.available &&
          (_city.isEmpty ||
              (d.city ?? '').toLowerCase() == _city.toLowerCase()))
      .toList(growable: false);

  void _pickBloodGroup() {
    AppNavigator.pushThemed(
      context,
      OptionPickerScreen(
        title: t(context, 'Blood Group'),
        options: BloodDataProvider.bloodGroups,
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
    final BloodDataProvider data = context.watch<BloodDataProvider>();
    final List<DonorModel> donors = _donors(data);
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
                place: _city.isEmpty
                    ? t(context, 'All cities')
                    : _city,
                // Flow: place selector -> Select City (48).
                onTap: () async {
                  await AppNavigator.pushThemed(
                    context,
                    const SelectCityScreen(),
                  );
                  if (mounted) {
                    setState(() => _city = AppPrefs.city ?? '');
                  }
                },
              ),
            ),
            Expanded(
              child: Stack(
                children: [
                  ListStatusView(
                    loading: data.isLoading,
                    error: data.hasError,
                    onRetry: data.retry,
                    child: RefreshIndicator(
                      onRefresh: () async {
                        setState(() => _refreshKey++);
                        data.retry();
                        await Future<void>.delayed(const Duration(milliseconds: 300));
                      },
                      child: donors.isEmpty
                          ? ListView(
                              physics: const AlwaysScrollableScrollPhysics(),
                              children: <Widget>[
                                SizedBox(
                                  height: MediaQuery.of(context).size.height *
                                      0.4,
                                  child: Column(
                                    mainAxisAlignment:
                                        MainAxisAlignment.center,
                                    children: <Widget>[
                                      EmptyStateView(
                                        message: t(
                                          context,
                                          'No donors yet. Be the first to donate!',
                                        ),
                                      ),
                                      const SizedBox(height: 12),
                                      AppPrimaryButton(
                                        label: t(context, 'Create Donor'),
                                        enabled: true,
                                        onPressed: () =>
                                            AppNavigator.pushThemed(
                                          context,
                                          const CreateDonorBloodScreen(),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            )
                          : PagedListView(
                              resetKey: _refreshKey,
                              physics: const AlwaysScrollableScrollPhysics(),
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
                                  // Flow: donor card (19) -> that donor's User
                                  // Profile (17).
                                  onTap: () => AppNavigator.push(
                                    context,
                                    ProfileDetailsScreen(
                                      subject: BloodDataService.donorSubject(
                                        donors[index],
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
                  ),
                  Positioned(
                    left: AppSizes.pagePadding,
                    right: AppSizes.pagePadding,
                    bottom: AppSizes.bloodDonorFilterBottom,
                    child: Center(
                      child: BloodFilterChip(
                        label:
                            '${t(context, _bloodGroup)} ${t(context, 'Blood')}',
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
