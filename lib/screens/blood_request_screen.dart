import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_sizes.dart';
import '../core/app_text_styles.dart';
import '../models/blood_request_model.dart';
import '../navigation/app_navigator.dart';
import '../services/app_prefs.dart';
import '../services/blood_data_provider.dart';
import 'package:provider/provider.dart';
import '../widgets/app_primary_button.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/blood_donor_widgets.dart';
import '../widgets/empty_state_view.dart';
import '../widgets/list_status_view.dart';
import '../widgets/option_picker_screen.dart';
import '../widgets/paged_list_view.dart';
import '../widgets/search_widgets.dart';
import 'create_request.dart';
import 'post_details_screen.dart';
import 'select_city_screen.dart';
import '../l10n/app_strings.dart';

/// Blood Request — request list with city / blood-group filter (flow 15).
///
/// Mirrors the Blood Donar list layout: place selector on top, request cards
/// in the middle and a floating blood-group selector at the bottom. The
/// selector is styled as a blood drop and opens the shared option picker;
/// the chosen group filters the list. Tapping a card opens Post Details.
class BloodRequestScreen extends StatefulWidget {
  const BloodRequestScreen({
    super.key,
    this.status,
    this.urgentOnly = false,
    this.allGroups = false,
  });

  /// Optional lifecycle filter ('open' / 'fulfilled' / 'closed').
  final String? status;

  /// When true only urgent requests are listed.
  final bool urgentOnly;

  /// When true the blood-group filter starts on "all groups" instead of 'B+'.
  final bool allGroups;

  @override
  State<BloodRequestScreen> createState() => _BloodRequestScreenState();
}

class _BloodRequestScreenState extends State<BloodRequestScreen> {
  late String _bloodGroup = widget.allGroups ? '' : 'B+';
  late String _city = AppPrefs.city ?? '';
  int _refreshKey = 0;

  // Public list = open requests + own closed ones (provider.visibleRequests),
  // then the optional status / urgency / group / city filters.
  List<BloodRequestModel> _requests(BloodDataProvider data) =>
      data.visibleRequests
      .where((BloodRequestModel r) =>
          (_bloodGroup.isEmpty || r.bloodType == _bloodGroup) &&
          (widget.status == null || r.status == widget.status) &&
          (!widget.urgentOnly || r.isUrgent) &&
          (_city.isEmpty ||
              (r.city ?? '').toLowerCase() == _city.toLowerCase()))
      .toList(growable: false);

  void _pickBloodGroup() {
    AppNavigator.pushThemed(
      context,
      OptionPickerScreen(
        title: t(context, 'Blood Group'),
        options: BloodDataProvider.bloodGroups,
        confirmLabel: t(context, 'Select'),
        initialSelection:
            _bloodGroup.isEmpty ? null : _bloodGroup,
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
    final List<BloodRequestModel> requests = _requests(data);
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            AuthTopBar(title: t(context, 'Blood Request')),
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
                      child: requests.isEmpty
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
                                          'No blood requests yet. Be the first to create one!',
                                        ),
                                      ),
                                      const SizedBox(height: 12),
                                      AppPrimaryButton(
                                        label: t(context, 'Create Request'),
                                        enabled: true,
                                        onPressed: () =>
                                            AppNavigator.pushThemed(
                                          context,
                                          const CreateRequestScreen(),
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
                              itemCount: requests.length,
                              separatorBuilder: (_, _) => const SizedBox(
                                height: AppSizes.bloodDonorCardGap,
                              ),
                              itemBuilder: (context, index) {
                                final BloodRequestModel request = requests[index];
                                return SearchRequestCard(
                                  title: request.title,
                                  hospital: request.hospitalName ?? '',
                                  date: request.dateLabel(
                                        Localizations.localeOf(context)
                                            .languageCode,
                                      ) ??
                                      '',
                                  onTap: () => AppNavigator.push(
                                    context,
                                    PostDetailsScreen(request: request),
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
                    child: Center(child: _BloodGroupFilterButton(
                      bloodGroup: _bloodGroup,
                      onTap: _pickBloodGroup,
                    )),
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

/// Floating blood-group selector: a pill containing a filled blood drop and
/// the current group. Tapping opens the shared option picker.
class _BloodGroupFilterButton extends StatelessWidget {
  final String bloodGroup;
  final VoidCallback onTap;

  const _BloodGroupFilterButton({
    required this.bloodGroup,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppSizes.bloodDonorFilterRadius);
    return Semantics(
      button: true,
      label: t(context, 'Filter by blood group, $bloodGroup'),
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            vertical: AppSizes.bloodDonorFilterTapPadding,
          ),
          child: Container(
            height: AppSizes.bloodDonorFilterHeight,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSizes.bloodDonorFilterHorizontalPadding,
            ),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: radius,
              border: Border.all(color: AppColors.primary),
              boxShadow: const [
                BoxShadow(
                  color: AppColors.cardShadow,
                  blurRadius: 12,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (bloodGroup.isEmpty)
                  Text(
                    t(context, 'All groups'),
                    style: AppTextStyles.filterLabel,
                  )
                else ...[
                  BloodGroupDrop(
                    bloodGroup: bloodGroup,
                    width: 20,
                    height: 24,
                    filled: true,
                    color: AppColors.primary,
                    textColor: Colors.white,
                    textSize: 9,
                  ),
                  const SizedBox(width: AppSizes.bloodDonorFilterTextGap),
                  Directionality(
                    textDirection: TextDirection.ltr,
                    child: Text(
                      '${t(context, bloodGroup)} ${t(context, 'Blood')}',
                      style: AppTextStyles.filterLabel,
                    ),
                  ),
                ],
                const SizedBox(width: AppSizes.bloodDonorFilterTextGap),
                const Icon(
                  Icons.keyboard_arrow_down,
                  size: 18,
                  color: AppColors.primary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
