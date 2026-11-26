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
import '../widgets/auth_widgets.dart';
import '../widgets/profile_details_widgets.dart';
import '../widgets/user_avatar.dart';
import '../services/blood_data_provider.dart';
import '../l10n/app_strings.dart';
import 'package:url_launcher/url_launcher.dart';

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
    return group.isEmpty ? t(context, 'Blood group not set') : '$group Blood';
  }

  String _age(UserModel user) {
    return user.dateOfBirth == null ? t(context, 'Not set') : '${user.age}';
  }

  String _about(UserModel user) {
    final about = (user.about ?? '').trim();
    return about.isEmpty ? 'No description yet.' : about;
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
                      ? () => launchUrl(
                            Uri(scheme: 'tel', path: user.mobile),
                          )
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
          // "Create Ads" shows the viewed person's own requests when we know
          // their uid; falls back to a hint when there are none.
          if (widget.subject?.ownerId != null)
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
                  ? () => launchUrl(Uri(scheme: 'tel', path: user.mobile))
                  : null,
            ),
            Expanded(
              child: _loadingOther && viewingOther
                  ? const Center(child: CircularProgressIndicator())
                  : ColoredBox(
                      color: AppColors.profileBodyBackground,
                      child: SingleChildScrollView(
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        child: _selectedTab == 0
                            ? _buildAboutTab(user)
                            : _buildCreateAdsTab(user),
                      ),
                    ),
            ),
          ],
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
              date: r.date ?? '',
            ),
          ),
      ],
    );
  }
}
