import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_colors.dart';
import '../core/app_sizes.dart';
import '../core/app_text_styles.dart';
import '../models/blood_request_model.dart';
import '../models/user_model.dart';
import '../navigation/app_navigator.dart';
import '../providers/user_provider.dart';
import '../screens/chat_screen.dart';
import '../services/user_service.dart';
import '../widgets/app_primary_button.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/blood_request_card.dart';
import '../widgets/empty_state_view.dart';
import '../widgets/list_status_view.dart';
import '../widgets/profile_details_widgets.dart';
import '../widgets/user_avatar.dart';
import '../services/blood_data_provider.dart';
import 'create_request.dart';
import 'post_details_screen.dart';
import 'settings/widgets/confirmation_dialog.dart';
import '../l10n/app_strings.dart';
import '../core/utils/phone_launcher.dart';

/// Public profile screen with two states: About and Create Ads.
///
/// [subject] carries the tapped person's identity (a donor or requester).
/// When present the screen shows THEIR data — fetched from the `users`
/// collection by `ownerId` — instead of the logged-in user's profile.
class ProfileDetailsScreen extends StatefulWidget {
  const ProfileDetailsScreen({super.key, this.subject});

  /// The person being viewed (donor card, search result, request contact…).
  final BloodRequestModel? subject;

  @override
  State<ProfileDetailsScreen> createState() => _ProfileDetailsScreenState();
}

class _ProfileDetailsScreenState extends State<ProfileDetailsScreen> {
  int _selectedTab = 0;
  Map<String, dynamic>? _otherUser;
  bool _loadingOther = false;

  @override
  void initState() {
    super.initState();
    final String? ownerId = widget.subject?.ownerId;
    if (ownerId != null && ownerId.isNotEmpty) {
      _loadingOther = true;
      UserService.getUser(ownerId).then((Map<String, dynamic>? data) {
        if (!mounted) return;
        setState(() {
          _otherUser = data;
          _loadingOther = false;
        });
      });
    }
  }

  void _onTabChanged(int index) {
    if (index == _selectedTab) return;
    setState(() => _selectedTab = index);
  }

  /// The profile being displayed: the other user when a subject was tapped,
  /// otherwise the signed-in user.
  UserModel _displayUser(UserModel me) {
    final BloodRequestModel? s = widget.subject;
    if (s == null) return me;
    final Map<String, dynamic>? data = _otherUser;
    if (data == null) {
      // Embedded fallback while the user doc loads.
      return UserModel(
        name: s.ownerName ?? s.title,
        mobile: s.phone ?? '',
        bloodGroup: s.bloodType,
        city: s.city,
      );
    }
    DateTime? dob;
    final Object? rawDob = data['dateOfBirth'];
    if (rawDob is String) dob = DateTime.tryParse(rawDob);
    return UserModel(
      name: (data['name'] as String?) ?? s.ownerName ?? s.title,
      email: (data['email'] as String?) ?? '',
      mobile: (data['mobile'] as String?) ?? s.phone ?? '',
      bloodGroup: (data['bloodGroup'] as String?) ?? s.bloodType,
      country: data['country'] as String?,
      city: (data['city'] as String?) ?? s.city,
      dateOfBirth: dob,
      gender: data['gender'] as String?,
      about: data['about'] as String?,
      avatarUrl: data['avatarUrl'] as String?,
    );
  }

  String _otherName() =>
      widget.subject?.ownerName ?? widget.subject?.title ?? '';

  /// Value shown in a detail row, with a safe empty-profile fallback.
  String _value(String? value) {
    final trimmed = (value ?? '').trim();
    return trimmed.isEmpty ? t(context, 'Not set') : trimmed;
  }

  String _bloodLine(UserModel user) {
    final group = (user.bloodGroup ?? '').trim();
    return group.isEmpty
        ? t(context, 'Blood group not set')
        : '$group ${t(context, 'Blood')}';
  }

  String _age(UserModel user) {
    return user.dateOfBirth == null ? t(context, 'Not set') : '${user.age}';
  }

  String _about(UserModel user) {
    final about = (user.about ?? '').trim();
    return about.isEmpty ? t(context, 'No description yet.') : about;
  }

  Widget _rowDivider() {
    return Padding(
      padding: const EdgeInsets.only(
        left: AppSizes.profileDetailsRowDividerLeft,
        right: AppSizes.profileDetailsRowDividerRight,
      ),
      child: Container(height: 1, color: AppColors.divider),
    );
  }

  Widget _buildAboutTab(UserModel user) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSizes.pagePadding,
        0,
        AppSizes.pagePadding,
        AppSizes.profileDetailsBottomPadding,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(
                AppSizes.profileDetailsCardRadius,
              ),
              boxShadow: const [
                BoxShadow(
                  color: AppColors.cardShadow,
                  blurRadius: 16,
                  offset: Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              children: [
                ProfileDetailsTabBar(
                  selectedIndex: _selectedTab,
                  onChanged: _onTabChanged,
                ),
                const SizedBox(height: AppSizes.profileDetailsTabListGap),
                ProfileDetailRow(
                  icon: Icons.person_outline,
                  label: t(context, 'Age'),
                  value: _age(user),
                ),
                _rowDivider(),
                ProfileDetailRow(
                  icon: Icons.location_on_outlined,
                  label: t(context, 'Gender'),
                  value: _value(user.gender),
                ),
                _rowDivider(),
                ProfileDetailRow(
                  icon: Icons.play_arrow_outlined,
                  label: t(context, 'City'),
                  value: _value(user.city),
                ),
                _rowDivider(),
                ProfileDetailRow(
                  icon: Icons.public,
                  label: t(context, 'Country'),
                  value: _value(user.country),
                ),
                _rowDivider(),
                ProfileDetailRow(
                  icon: Icons.phone_outlined,
                  label: t(context, 'Mobile'),
                  value: _value(user.mobile),
                  onTap: user.mobile.isNotEmpty
                      ? () => launchPhoneDialer(context, user.mobile)
                      : null,
                ),
                _rowDivider(),
                ProfileDetailRow(
                  icon: Icons.email_outlined,
                  label: t(context, 'Email'),
                  value: _value(user.email),
                ),
                const SizedBox(
                  height: AppSizes.profileDetailsCardBottomPadding,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSizes.profileDetailsSectionGap),
          Text(t(context, 'About User'), style: AppTextStyles.sectionTitle),
          const SizedBox(height: AppSizes.profileDetailsParagraphGap),
          Text(_about(user), style: AppTextStyles.bodyMutedDark),
        ],
      ),
    );
  }

  Widget _buildCreateAdsTab(UserModel user) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSizes.pagePadding,
        0,
        AppSizes.pagePadding,
        AppSizes.profileDetailsBottomPadding,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ProfileDetailsTabBar(
            selectedIndex: _selectedTab,
            onChanged: _onTabChanged,
          ),
          const SizedBox(height: AppSizes.profileDetailsAdCardGap),
          // Viewing YOURSELF: live own requests with Close/Delete actions.
          // Viewing someone else: their public requests.
          if (widget.subject == null)
            const _MyRequestsTab()
          else if (widget.subject?.ownerId != null)
            _OtherUserRequests(ownerId: widget.subject!.ownerId!)
          else
            ProfileAdCard(
              bloodType: user.bloodGroup ?? 'O+',
              title: user.name,
              hospital: user.city ?? '',
              date: '',
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final UserModel me = context.watch<UserProvider>().user;
    final UserModel user = _displayUser(me);
    final bool viewingOther = widget.subject != null;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            AuthTopBar(
              title: viewingOther ? _otherName() : 'Profile Details',
              height: AppSizes.profileDetailsTopBarHeight,
              dividerHeight: 1,
              dividerColor: AppColors.divider,
            ),
            ProfileDetailsHeader(
              name: _value(user.name),
              bloodGroup: _bloodLine(user),
              avatar: UserAvatar(
                size: AppSizes.profileDetailsAvatarSize,
                avatarUrl: user.avatarUrl,
                avatarPath: user.avatarPath,
              ),
              // Flow: Chat Now (17) -> Chat (36) with this person.
              onChat: () => AppNavigator.push(
                context,
                ChatScreen(
                  otherUserId: viewingOther ? widget.subject?.ownerId : null,
                  otherName: viewingOther ? _otherName() : user.name,
                ),
              ),
              onCall: user.mobile.isNotEmpty
                  ? () => launchPhoneDialer(context, user.mobile)
                  : null,
            ),
            Expanded(
              child: _loadingOther && viewingOther
                  ? const Center(child: CircularProgressIndicator())
                  : ColoredBox(
                      color: AppColors.profileBodyBackground,
                      child: RefreshIndicator(
                        onRefresh: () async {
                          context.read<BloodDataProvider>().retry();
                          await Future<void>.delayed(
                            const Duration(milliseconds: 300),
                          );
                        },
                        child: SingleChildScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          keyboardDismissBehavior:
                              ScrollViewKeyboardDismissBehavior.onDrag,
                          child: _selectedTab == 0
                              ? _buildAboutTab(user)
                              : _buildCreateAdsTab(user),
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Create Ads" tab on the user's OWN profile: every request they created,
/// live from Firestore (newest first — the provider stream is already
/// ordered), each with small Close/Reopen and Delete actions.
class _MyRequestsTab extends StatelessWidget {
  const _MyRequestsTab();

  Future<void> _confirm(
    BuildContext context, {
    required String title,
    required String message,
    required String confirmLabel,
    required Future<bool> Function() action,
  }) async {
    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => SettingsConfirmationDialog(
        title: t(dialogContext, title),
        message: t(dialogContext, message),
        leftLabel: t(dialogContext, 'Cancel'),
        rightLabel: t(dialogContext, confirmLabel),
        onLeft: () => Navigator.of(dialogContext).pop(false),
        onRight: () => Navigator.of(dialogContext).pop(true),
      ),
    );
    if (ok != true || !context.mounted) return;
    final bool done = await action();
    if (!context.mounted) return;
    if (!done) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(t(context, 'Something went wrong. Try again.'))),
      );
    }
  }

  void _toggleStatus(BuildContext context, BloodRequestModel r) {
    final bool closing = r.isOpen;
    _confirm(
      context,
      title: closing ? 'Close request' : 'Reopen request',
      message: closing
          ? 'Close this request? It will be hidden from other users.'
          : 'Reopen this request? It will be visible to everyone again.',
      confirmLabel: closing ? 'Close' : 'Reopen',
      action: () => context.read<BloodDataProvider>().setRequestStatus(
            r.id ?? '',
            closing ? 'closed' : 'open',
          ),
    );
  }

  void _delete(BuildContext context, BloodRequestModel r) {
    _confirm(
      context,
      title: 'Delete request',
      message: 'Delete this request permanently? This cannot be undone.',
      confirmLabel: 'Delete',
      action: () => context.read<BloodDataProvider>().deleteRequest(r),
    );
  }

  @override
  Widget build(BuildContext context) {
    final String? myUid = FirebaseAuth.instance.currentUser?.uid;
    final BloodDataProvider data = context.watch<BloodDataProvider>();
    final List<BloodRequestModel> mine = data.requests
        .where((BloodRequestModel r) => r.ownerId == myUid)
        .toList(growable: false);
    if (data.isLoading) {
      return const ListStatusView(
        loading: true,
        child: SizedBox(height: 120),
      );
    }
    if (data.hasError) {
      return ListStatusView(
        error: true,
        onRetry: data.retry,
        child: const SizedBox(height: 120),
      );
    }
    if (mine.isEmpty) {
      return Column(
        children: [
          EmptyStateView(message: t(context, 'No requests yet')),
          const SizedBox(height: 12),
          AppPrimaryButton(
            label: t(context, 'Create Request'),
            enabled: true,
            onPressed: () => AppNavigator.pushThemed(
              context,
              const CreateRequestScreen(),
            ),
          ),
        ],
      );
    }
    return Column(
      children: [
        for (final BloodRequestModel r in mine)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                BloodRequestCard(
                  request: r,
                  onTap: () => AppNavigator.push(
                    context,
                    PostDetailsScreen(request: r),
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    if (r.isExpired) ...[
                      _ExpiredChip(label: t(context, 'Expired')),
                      const SizedBox(width: 8),
                    ],
                    _MiniAction(
                      label: r.isOpen
                          ? t(context, 'Close request')
                          : t(context, 'Reopen'),
                      onTap: () => _toggleStatus(context, r),
                    ),
                    const SizedBox(width: 8),
                    _MiniAction(
                      label: t(context, 'Delete request'),
                      danger: true,
                      onTap: () => _delete(context, r),
                    ),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Small "Expired" chip shown on the owner's My Requests rows.
class _ExpiredChip extends StatelessWidget {
  const _ExpiredChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF7E6),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFF5B82E)),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: Color(0xFFB8860B),
        ),
      ),
    );
  }
}

/// Small text action used on each "My Requests" row.
class _MiniAction extends StatelessWidget {
  const _MiniAction({
    required this.label,
    required this.onTap,
    this.danger = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final Color color = danger ? const Color(0xFFFF4747) : AppColors.primary;
    return InkWell(
      borderRadius: BorderRadius.circular(6),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ),
      ),
    );
  }
}

/// Lists the viewed person's own blood requests in the Create Ads tab.
class _OtherUserRequests extends StatelessWidget {
  const _OtherUserRequests({required this.ownerId});

  final String ownerId;

  @override
  Widget build(BuildContext context) {
    final List<BloodRequestModel> mine = context
        .watch<BloodDataProvider>()
        .visibleRequests
        .where((BloodRequestModel r) => r.ownerId == ownerId)
        .toList(growable: false);
    if (mine.isEmpty) {
      return ProfileAdCard(
        bloodType: 'O+',
        title: t(context, 'No posts yet'),
        hospital: '',
        date: '',
      );
    }
    return Column(
      children: [
        for (final BloodRequestModel r in mine)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: ProfileAdCard(
              bloodType: r.bloodType,
              title: r.title,
              hospital: r.hospitalName ?? '',
              date: r.dateLabel(
                    Localizations.localeOf(context).languageCode,
                  ) ??
                  '',
            ),
          ),
      ],
    );
  }
}
