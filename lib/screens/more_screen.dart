import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/app_colors.dart';
import '../navigation/app_navigator.dart';
import '../providers/user_provider.dart';
import '../widgets/custom_bottom_nav_bar.dart';
import '../widgets/more_menu_list.dart';
import 'profile_setup/profile_setup_step1_screen.dart';

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  static const Color _dividerColor = Color(0xFFF4F4F7);
  static const Color _subTextColor = Color(0xFF6E6B6B);

  @override
  Widget build(BuildContext context) {
    final user = context.watch<UserProvider>().user;
    final bloodGroup = (user.bloodGroup ?? '').trim();

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(
              height: 56,
              child: Center(
                child: Text(
                  'More',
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
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                      child: Stack(
                        children: [
                          Positioned(
                            top: 0,
                            right: 0,
                            child: InkWell(
                              // Flow: edit (pencil) icon -> Profile Setup (09-13).
                              onTap: () => AppNavigator.pushThemed(
                                context,
                                const ProfileSetupStep1Screen(),
                              ),
                              borderRadius: BorderRadius.circular(16),
                              child: const Padding(
                                padding: EdgeInsets.all(4),
                                child: Icon(
                                  Icons.edit_outlined,
                                  size: 22,
                                  color: _subTextColor,
                                ),
                              ),
                            ),
                          ),
                          SizedBox(
                            width: double.infinity,
                            child: Column(
                              children: [
                                const SizedBox(height: 4),
                                ClipOval(
                                  child: Image.asset(
                                    user.avatarAsset,
                                    width: 80,
                                    height: 80,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) => const Icon(
                                      Icons.person_outline,
                                      size: 40,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  user.name.isEmpty
                                      ? 'User name'
                                      : user.name,
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.text,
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
                                    color: _subTextColor,
                                  ),
                                ),
                              ],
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
