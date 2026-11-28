import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/app_colors.dart';
import '../navigation/app_navigator.dart';
import '../providers/user_provider.dart';
import '../widgets/custom_bottom_nav_bar.dart';
import '../widgets/more_menu_list.dart';
import '../widgets/user_avatar.dart';
import 'profile_setup/profile_setup_step1_screen.dart';
import '../l10n/app_strings.dart';

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  static const Color _dividerColor = Color(0xFFF4F4F7);

  @override
  Widget build(BuildContext context) {
    final user = context.watch<UserProvider>().user;
    final bloodGroup = (user.bloodGroup ?? '').trim();

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            SizedBox(
              height: 56,
              child: Center(
                child: Text(
                  t(context, 'More'),
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: AppColors.text,
                  ),
                ),
              ),
            ),
            const Divider(height: 1, thickness: 1, color: _dividerColor),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.only(bottom: 16),
                child: Column(
                  children: [
                    // Header per Screen/29.2_More.png: circle avatar
                    // overlapping a red container.
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 56, 20, 12),
                      child: Stack(
                        clipBehavior: Clip.none,
                        alignment: Alignment.topCenter,
                        children: [
                          Container(
                            width: double.infinity,
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            padding: const EdgeInsets.fromLTRB(16, 54, 16, 20),
                            child: Column(
                              children: [
                                Text(
                                  user.name.isEmpty
                                      ? t(context, 'User name')
                                      : user.name,
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  bloodGroup.isEmpty
                                      ? 'Blood Group: Not set'
                                      : 'Blood Group: $bloodGroup',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w400,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          PositionedDirectional(
                            top: 12,
                            end: 12,
                            child: InkWell(
                              // Flow: edit (pencil) icon -> Profile Setup (09-13).
                              onTap: () => AppNavigator.pushThemed(
                                context,
                                const ProfileSetupStep1Screen(isEdit: true),
                              ),
                              borderRadius: BorderRadius.circular(16),
                              child: const Padding(
                                padding: EdgeInsets.all(4),
                                child: Icon(
                                  Icons.edit_outlined,
                                  size: 20,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            top: -40,
                            child: GestureDetector(
                              // Own avatar -> Profile Setup (edit mode).
                              onTap: () => AppNavigator.pushThemed(
                                context,
                                const ProfileSetupStep1Screen(isEdit: true),
                              ),
                              child: Container(
                                padding: const EdgeInsets.all(3),
                                decoration: const BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                ),
                                child: UserAvatar(
                                  size: 76,
                                  avatarUrl: user.avatarUrl,
                                  avatarPath: user.avatarPath,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Divider(
                      height: 1,
                      thickness: 1,
                      indent: 20,
                      endIndent: 20,
                      color: _dividerColor,
                    ),
                    const MoreMenuList(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: const CustomBottomNavBar(currentIndex: 2),
    );
  }
}
