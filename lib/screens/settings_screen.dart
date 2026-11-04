import 'package:flutter/material.dart';

import '../core/app_dimens.dart';
import '../core/app_text_styles.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/settings_row.dart';

/// Settings screen rebuilt from docs/specs/42_settings.md.
class SettingsScreen extends StatelessWidget {
  final VoidCallback? onBack;

  const SettingsScreen({super.key, this.onBack});

  static const List<_SettingsItem> _items = [
    _SettingsItem(
      label: 'Language',
      icon: Icons.language,
      background: Color(0xFFFEF4DE),
    ),
    _SettingsItem(
      label: 'Country',
      icon: Icons.public,
      background: Color(0xFFE0F2FE),
    ),
    _SettingsItem(
      label: 'Mood',
      icon: Icons.mood,
      background: Color(0xFFF5F5F8),
      accentIcon: Icons.favorite,
    ),
    _SettingsItem(
      label: 'notification Received',
      icon: Icons.notifications_none,
      background: Color(0xFFE5E5FE),
      accentIcon: Icons.notifications_active,
    ),
    _SettingsItem(
      label: 'Privacy Policy',
      icon: Icons.lock_outline,
      background: Color(0xFFFFE2E8),
    ),
    _SettingsItem(
      label: 'Rate US',
      icon: Icons.star_border,
      background: Color(0xFFFFF4DE),
    ),
    _SettingsItem(
      label: 'Share App',
      icon: Icons.share,
      background: Color(0xFFE6E5FD),
    ),
    _SettingsItem(
      label: 'Delete Account',
      icon: Icons.delete_outline,
      background: Color(0xFFFDE5FC),
    ),
    _SettingsItem(
      label: 'Logout',
      icon: Icons.logout,
      background: Color(0xFFFEE7E7),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AuthTopBar(
                title: 'Settings',
                titleStyle: AppTextStyles.listSectionTitle.copyWith(
                  color: Colors.black,
                ),
                showDivider: false,
                onBack: onBack ?? () {
                  Navigator.of(context).maybePop();
                },
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppDimens.screenPadding,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 36),
                    for (final item in _items)
                      SettingsRow(
                        label: item.label,
                        icon: item.icon,
                        background: item.background,
                        accentIcon: item.accentIcon,
                      ),
                    const SizedBox(height: AppDimens.xl),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SettingsItem {
  final String label;
  final IconData icon;
  final Color background;
  final IconData? accentIcon;

  const _SettingsItem({
    required this.label,
    required this.icon,
    required this.background,
    this.accentIcon,
  });
}
