import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/profile_options.dart';
import '../../../../core/theme/bl_colors.dart';
import '../../../../l10n/app_strings.dart';
import '../../data/models/blood_request_model.dart';
import '../../../auth/presentation/models/user_model.dart';
import '../../../../core/navigation/app_navigator.dart';
import '../../../../core/navigation/home_tabs.dart';
import '../../../auth/presentation/providers/user_provider.dart';
import '../../../notifications/data/services/app_prefs.dart';
import '../../data/services/blood_data_provider.dart';
import '../../data/services/blood_data_service.dart';
import '../../../notifications/data/services/notification_service.dart';
import '../../../../core/widgets/bl/bl_directory.dart';
import '../../../community/presentation/widgets/empty_state_view.dart';
import '../../../community/presentation/widgets/list_status_view.dart';
import '../../../../core/widgets/option_picker_screen.dart';
import '../../../community/presentation/widgets/paged_list_view.dart';
import '../screens/create_request.dart';
import '../../../community/presentation/screens/guide_screen.dart';
import '../../../community/presentation/screens/home/widgets/home_bottom_nav.dart';
import '../screens/post_details_screen.dart';
import '../../../account/presentation/screens/profile_setup/profile_setup_step1_screen.dart';

/// Blood Request — request list with city / blood-group filter (flow 15).
///
/// New design: directory header, city + blood-group + filters pills, a
/// live count line ("N requests near CITY") with a Newest sort, and
/// request cards. Tapping a card opens Post Details.
class BloodRequestScreen extends StatefulWidget {
  const BloodRequestScreen({
    super.key,
    this.status,
    this.urgentOnly = false,
    this.allGroups = false,
    this.initialGroup,
    this.initialGovernorate,
  });

  /// Optional lifecycle filter ('open' / 'fulfilled' / 'closed').
  final String? status;

  /// When true only urgent requests are listed.
  final bool urgentOnly;

  /// When true the blood-group filter starts on "all groups" instead of 'B+'.
  final bool allGroups;

  /// Optional blood group to preselect (e.g. the donation-reminder
  /// shortcut opens requests matching the user's own group).
  final String? initialGroup;

  /// Optional governorate to preselect (e.g. the demand-ranking screen
  /// opens one governorate's open requests).
  final String? initialGovernorate;

  @override
  State<BloodRequestScreen> createState() => _BloodRequestScreenState();
}

/// U8 sort options for request lists.
enum _RequestSort { newest, urgent, pledged }

class _BloodRequestScreenState extends State<BloodRequestScreen> {
  /// Stable stream (perf round).
  late final _unreadCountStream = NotificationService.unreadCountStream();
  late String _bloodGroup = widget.initialGroup ??
      (widget.allGroups ? '' : 'B+');
  late String _city;
  int _refreshKey = 0;
  _RequestSort _sort = _RequestSort.newest;

  @override
  void initState() {
    super.initState();
    // Default scope = the governorate on the user document (Firestore-
    // synced, identical on every device); AppPrefs is only a fallback.
    final String? profileCity =
        context.read<UserProvider>().user.city?.trim();
    String candidate =
        (widget.initialGovernorate?.trim().isNotEmpty ?? false)
            ? widget.initialGovernorate!.trim()
            : (profileCity != null && profileCity.isNotEmpty)
                ? profileCity
                : (AppPrefs.city ?? '');
    // A stale free-text city (older app versions allowed typing) is not
    // a governorate — it would filter every request out and show a pill
    // value the picker can't match. Fall back to "all" instead.
    if (candidate.isNotEmpty && !profileGovernorates.contains(candidate)) {
      candidate = '';
    }
    _city = candidate;
  }

  /// Governorate scope picker: "All governorates" or one governorate.
  /// Local view filter only — never rewrites the profile governorate.
  void _pickGovernorate() {
    final String allLabel = t(context, 'All governorates');
    AppNavigator.push(
      context,
      OptionPickerScreen(
        title: t(context, 'Governorate'),
        options: <String>[allLabel, ...profileGovernorates],
        confirmLabel: t(context, 'Select'),
        initialSelection: _city.isEmpty ? allLabel : _city,
        onConfirm: (String value) {
          setState(() => _city = value == allLabel ? '' : value);
          Navigator.of(context).maybePop();
        },
      ),
    );
  }

  // Public list = open requests + own closed ones (provider.visibleRequests),
  // then the optional status / urgency / group / city filters.
  List<BloodRequestModel> _requests(BloodDataProvider data) =>
      data.visibleRequests
          .where((BloodRequestModel r) =>
              (_bloodGroup.isEmpty || r.bloodType == _bloodGroup) &&
              (widget.status == null || r.status == widget.status) &&
              (!widget.urgentOnly || r.isUrgent) &&
              (_city.isEmpty ||
                  BloodDataService.cityKey(r.city) ==
                      BloodDataService.cityKey(_city)))
          .toList(growable: false)
        ..sort((BloodRequestModel a, BloodRequestModel b) {
          // T10: urgent requests ALWAYS lead every list, regardless of
          // the chosen sort; the sort applies inside each group.
          if (a.isUrgent != b.isUrgent) {
            return a.isUrgent ? -1 : 1;
          }
          switch (_sort) {
            case _RequestSort.urgent:
              // Soonest neededBy first; requests without a deadline last.
              final DateTime? ab = a.neededBy;
              final DateTime? bb = b.neededBy;
              if (ab == null && bb == null) break;
              if (ab == null) return 1;
              if (bb == null) return -1;
              return ab.compareTo(bb);
            case _RequestSort.pledged:
              final int cmp = b.pledgedUnits.compareTo(a.pledgedUnits);
              if (cmp != 0) return cmp;
              break;
            case _RequestSort.newest:
              break;
          }
          // Default / tie-break: newest first.
          final DateTime? ac = a.createdAt;
          final DateTime? bc = b.createdAt;
          if (ac == null && bc == null) return 0;
          if (ac == null) return 1;
          if (bc == null) return -1;
          return bc.compareTo(ac);
        });

  void _pickBloodGroup() {
    AppNavigator.push(
      context,
      OptionPickerScreen(
        title: t(context, 'Blood Group'),
        // "All" restores the unfiltered list — the picker used to offer
        // no way back to every blood group once one was picked.
        options: <String>[t(context, 'All'), ...BloodDataProvider.bloodGroups],
        confirmLabel: t(context, 'Select'),
        initialSelection:
            _bloodGroup.isEmpty ? t(context, 'All') : _bloodGroup,
        onConfirm: (String group) {
          setState(() =>
              _bloodGroup = group == t(context, 'All') ? '' : group);
          Navigator.of(context).maybePop();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.bl;
    final BloodDataProvider data = context.watch<BloodDataProvider>();
    final UserModel user = context.watch<UserProvider>().user;
    final List<BloodRequestModel> requests = _requests(data);
    final String languageCode =
        Localizations.localeOf(context).languageCode;
    final String place =
        _city.isEmpty ? t(context, 'All governorates') : _city;

    return Scaffold(
      extendBody: true,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            StreamBuilder<int>(
              stream: _unreadCountStream,
              initialData: 0,
              builder: (context, snapshot) => BlDirectoryHeader(
                title: t(
                  context,
                  widget.urgentOnly
                      ? 'Urgent Requests'
                      : 'Blood requests',
                ),
                user: user,
                badgeCount: snapshot.data ?? 0,
                onAvatarTap: () => AppNavigator.push(
                  context,
                  const ProfileSetupStep1Screen(isEdit: true),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  BlFilterPill(
                    label: place,
                    icon: Icons.place_outlined,
                    onTap: _pickGovernorate,
                  ),
                  BlFilterPill(
                    label: _bloodGroup.isEmpty
                        ? t(context, 'All groups')
                        : '$_bloodGroup ${t(context, 'Blood')}',
                    icon: Icons.bloodtype_outlined,
                    onTap: _pickBloodGroup,
                    selected: _bloodGroup.isNotEmpty,
                  ),
                  // U8: sort menu — newest / urgent / most pledged.
                  PopupMenuButton<_RequestSort>(
                    icon: Icon(Icons.sort_rounded, color: c.inkMuted, size: 20),
                    tooltip: t(context, 'Sort'),
                    onSelected: (_RequestSort s) => setState(() => _sort = s),
                    itemBuilder: (context) => <PopupMenuEntry<_RequestSort>>[
                      for (final _RequestSort s in _RequestSort.values)
                        PopupMenuItem<_RequestSort>(
                          value: s,
                          child: Row(
                            children: <Widget>[
                              if (_sort == s)
                                Icon(Icons.check_rounded,
                                    size: 18, color: c.crimson)
                              else
                                const SizedBox(width: 18),
                              const SizedBox(width: 8),
                              Text(t(context, switch (s) {
                                _RequestSort.newest => 'Newest',
                                _RequestSort.urgent => 'Urgent first',
                                _RequestSort.pledged => 'Most pledged',
                              })),
                            ],
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      '${requests.length} ${t(context, 'requests near')} ${_city.isEmpty ? '' : place}'.trim(),
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.copyWith(color: c.hint),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  // Sort pill reflects the ACTIVE sort and opens the same
                  // menu as the top-bar icon — it used to always read
                  // "Newest" regardless of the chosen order.
                  PopupMenuButton<_RequestSort>(
                    onSelected: (_RequestSort s) =>
                        setState(() => _sort = s),
                    itemBuilder: (context) => <PopupMenuEntry<_RequestSort>>[
                      for (final _RequestSort s in _RequestSort.values)
                        PopupMenuItem<_RequestSort>(
                          value: s,
                          child: Text(t(context, switch (s) {
                            _RequestSort.newest => 'Newest',
                            _RequestSort.urgent => 'Urgent first',
                            _RequestSort.pledged => 'Most pledged',
                          })),
                        ),
                    ],
                    child: BlFilterPill(
                      label: t(context, switch (_sort) {
                        _RequestSort.newest => 'Newest',
                        _RequestSort.urgent => 'Urgent first',
                        _RequestSort.pledged => 'Most pledged',
                      }),
                      icon: Icons.swap_vert,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListStatusView(
                loading: data.isLoading,
                error: data.hasError,
                onRetry: data.retry,
                child: RefreshIndicator(
                  onRefresh: () async {
                    setState(() => _refreshKey++);
                    data.retry();
                    await Future<void>.delayed(
                        const Duration(milliseconds: 300));
                  },
                  child: requests.isEmpty
                      ? ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.all(16),
                          children: <Widget>[
                            const SizedBox(height: 80),
                            EmptyStateView(
                              message: t(
                                context,
                                'No blood requests yet. Be the first to create one!',
                              ),
                              actionLabel: t(context, 'Create Request'),
                              onAction: () => AppNavigator.push(
                                context,
                                const CreateRequestScreen(),
                              ),
                              // T14: guide reachable from empty states.
                              secondaryActionLabel:
                                  t(context, 'How donating works'),
                              onSecondaryAction: () =>
                                  AppNavigator.push(context,
                                      const BeginnerGuideScreen()),
                            ),
                          ],
                        )
                      : PagedListView(
                          resetKey: _refreshKey,
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(
                              16, 12, 16, 120),
                          keyboardDismissBehavior:
                              ScrollViewKeyboardDismissBehavior.onDrag,
                          itemCount: requests.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            final BloodRequestModel request =
                                requests[index];
                            return BlRequestCard(
                              request: request,
                              languageCode: languageCode,
                              onTap: () => AppNavigator.push(
                                context,
                                PostDetailsScreen(request: request),
                              ),
                            );
                          },
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: HomeBottomNav(
        selectedIndex: 1,
        onItemSelected: (int index) => goToHomeTab(context, index),
      ),
    );
  }
}
