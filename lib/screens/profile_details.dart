import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_colors.dart';
import '../core/app_sizes.dart';
import '../core/app_text_styles.dart';
import '../models/user_model.dart';
import '../navigation/app_navigator.dart';
import '../providers/user_provider.dart';
import '../screens/chat_screen.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/profile_details_widgets.dart';
import '../l10n/app_strings.dart';

/// Public profile screen with two states: About and Create Ads.
class ProfileDetailsScreen extends StatefulWidget {
  const ProfileDetailsScreen({super.key});

  @override
  State<ProfileDetailsScreen> createState() => _ProfileDetailsScreenState();
}

class _ProfileDetailsScreenState extends State<ProfileDetailsScreen> {
  int _selectedTab = 0;

  void _onTabChanged(int index) {
    if (index == _selectedTab) return;
    setState(() => _selectedTab = index);
  }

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
          const SizedBox(height: AppSizes.profileDetailsSectionGap),
          Text(t(context, 'Social Media'), style: AppTextStyles.sectionTitle),
          const SizedBox(height: AppSizes.profileDetailsSocialIconsGap),
          Wrap(
            spacing: AppSizes.profileDetailsSocialItemGap,
            runSpacing: AppSizes.profileDetailsSocialItemGap,
            children: [
              ProfileSocialButton(
                icon: Icons.facebook,
                color: AppColors.facebook,
                semanticLabel: 'Facebook',
                onPressed: () {},
              ),
              ProfileSocialButton(
                icon: Icons.alternate_email,
                color: AppColors.twitter,
                semanticLabel: 'Twitter',
                onPressed: () {},
              ),
              ProfileSocialButton(
                icon: Icons.send,
                color: AppColors.telegram,
                semanticLabel: 'Telegram',
                onPressed: () {},
              ),
              ProfileSocialButton(
                icon: Icons.work_outline,
                color: AppColors.linkedin,
                semanticLabel: 'LinkedIn',
                onPressed: () {},
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCreateAdsTab() {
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
          const ProfileAdCard(
            bloodType: 'B+',
            title: 'Emergency B+ Blood Needed',
            hospital: 'Hospital Name',
            date: '12 Feb 2022',
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<UserProvider>().user;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            const AuthTopBar(
              title: 'Profile Details',
              height: AppSizes.profileDetailsTopBarHeight,
              dividerHeight: 1,
              dividerColor: AppColors.divider,
            ),
            ProfileDetailsHeader(
              name: _value(user.name),
              bloodGroup: _bloodLine(user),
              // Flow: Chat Now (17) -> Chat (36).
              onChat: () =>
                  AppNavigator.push(context, const ChatScreen()),
              onCall: () {},
            ),
            Expanded(
              child: ColoredBox(
                color: AppColors.profileBodyBackground,
                child: SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  child: _selectedTab == 0
                      ? _buildAboutTab(user)
                      : _buildCreateAdsTab(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
