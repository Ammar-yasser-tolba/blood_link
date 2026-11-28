import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../core/app_dimens.dart';
import '../core/app_text_styles.dart';
import '../navigation/app_navigator.dart';
import '../services/app_prefs.dart';
import '../services/user_service.dart';
import '../widgets/auth_widgets.dart';
import 'change_password_screen.dart';
import 'country_screen.dart';
import 'delete_account_screen.dart';
import 'language_screen.dart';
import 'logout_screen.dart';
import 'privacy_policy_screen.dart';
import 'theme_screen.dart';
import '../l10n/app_strings.dart';

/// Settings screen rebuilt from the design (42_settings).
class SettingsScreen extends StatefulWidget {
  final VoidCallback? onBack;

  const SettingsScreen({super.key, this.onBack});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late bool _notificationsEnabled;

  @override
  void initState() {
    super.initState();
    _notificationsEnabled = AppPrefs.notificationsEnabled;
  }

  void _setNotifications(bool value) {
    setState(() => _notificationsEnabled = value);
    AppPrefs.setNotificationsEnabled(value);
    UserService.updateRaw(<String, Object?>{'notificationsEnabled': value});
  }

  void _shareApp() {
    SharePlus.instance.share(
      ShareParams(text: 'Blood Link — find blood donors and requests near you.'),
    );
  }

  Future<void> _rateApp() async {
    int selected = AppPrefs.rating ?? 0;
    final int? rating = await showDialog<int>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(t(context, 'Rate Us')),
          content: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              for (int i = 1; i <= 5; i++)
                IconButton(
                  icon: Icon(
                    i <= selected ? Icons.star : Icons.star_border,
                    color: const Color(0xFFF5B82E),
                    size: 32,
                  ),
                  onPressed: () => setDialogState(() => selected = i),
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(t(context, 'Cancel')),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(selected),
              child: Text(t(context, 'Save')),
            ),
          ],
        ),
      ),
    );
    if (rating != null && rating > 0) {
      await AppPrefs.setRating(rating);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(t(context, 'Thanks for your rating!'))),
        );
      }
    }
  }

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
                title: t(context, 'Settings'),
                titleStyle: AppTextStyles.listSectionTitle.copyWith(
                  color: Colors.black,
                ),
                showDivider: true,
                onBack: widget.onBack ??
                    () {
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
                    _Row(
                      label: t(context, 'Language'),
                      icon: Icons.language,
                      iconColor: const Color(0xFFF5B82E),
                      background: const Color(0xFFFEF1D6),
                      // Flow: Settings -> Language (46).
                      onTap: () => AppNavigator.push(
                        context,
                        const LanguageScreen(),
                      ),
                    ),
                    _Row(
                      label: t(context, 'Theme'),
                      icon: Icons.brightness_6_outlined,
                      iconColor: const Color(0xFFCB1E3E),
                      background: const Color(0xFFFBEFF1),
                      // Theme picker: System / Light / Dark.
                      onTap: () => AppNavigator.push(
                        context,
                        const ThemeScreen(),
                      ),
                    ),
                    _Row(
                      label: t(context, 'Country'),
                      icon: Icons.location_on,
                      iconColor: const Color(0xFF4DB8F5),
                      background: const Color(0xFFDDF0FD),
                      // Flow: Settings -> Country (47).
                      onTap: () => AppNavigator.push(
                        context,
                        const CountryScreen(),
                      ),
                    ),
                    _Row(
                      label: t(context, 'notification Received'),
                      icon: Icons.notifications,
                      iconColor: const Color(0xFF8B7CF0),
                      background: const Color(0xFFE5E3FB),
                      switchValue: _notificationsEnabled,
                      onSwitchChanged: _setNotifications,
                    ),
                    _Row(
                      label: t(context, 'Privacy Policy'),
                      icon: Icons.privacy_tip,
                      iconColor: const Color(0xFFF2708A),
                      background: const Color(0xFFFFE0E7),
                      // Flow: Settings -> Privacy Policy (49).
                      onTap: () => AppNavigator.push(
                        context,
                        const PrivacyPolicyScreen(),
                      ),
                    ),
                    _Row(
                      label: t(context, 'Rate Us'),
                      icon: Icons.star,
                      iconColor: const Color(0xFF2E9BF5),
                      background: const Color(0xFFD9EEFC),
                      onTap: _rateApp,
                    ),
                    _Row(
                      label: t(context, 'Share App'),
                      icon: Icons.near_me,
                      iconColor: const Color(0xFF7C6CF2),
                      background: const Color(0xFFE4E2FB),
                      onTap: _shareApp,
                    ),
                    _Row(
                      label: t(context, 'Change password'),
                      icon: Icons.lock_outline,
                      iconColor: const Color(0xFF2E9BF5),
                      background: const Color(0xFFD9EEFC),
                      onTap: () => AppNavigator.push(
                        context,
                        const ChangePasswordScreen(),
                      ),
                    ),
                    _Row(
                      label: t(context, 'Delete Account'),
                      icon: Icons.cancel,
                      iconColor: const Color(0xFFE76BE0),
                      background: const Color(0xFFFCE3FB),
                      // Flow: Settings -> Delete Account (50).
                      onTap: () => AppNavigator.push(
                        context,
                        const DeleteAccountScreen(),
                      ),
                    ),
                    _Row(
                      label: t(context, 'Logout'),
                      icon: Icons.logout,
                      iconColor: const Color(0xFFF0605E),
                      background: const Color(0xFFFDE2E2),
                      // Flow: Settings -> Logout (51).
                      onTap: () => AppNavigator.push(
                        context,
                        const LogoutScreen(),
                      ),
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

class _Row extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color iconColor;
  final Color background;
  final VoidCallback? onTap;

  /// If [onSwitchChanged] is set, a Switch is shown instead of the arrow.
  final bool switchValue;
  final ValueChanged<bool>? onSwitchChanged;

  const _Row({
    required this.label,
    required this.icon,
    required this.iconColor,
    required this.background,
    this.onTap,
    this.switchValue = false,
    this.onSwitchChanged,
  });

  @override
  Widget build(BuildContext context) {
    final hasSwitch = onSwitchChanged != null;

    return Container(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFFE8E8EC))),
      ),
      child: InkWell(
        onTap: hasSwitch ? () => onSwitchChanged!(!switchValue) : onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 64),
          child: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: background,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 16, color: iconColor),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: Colors.black,
                  ),
                ),
              ),
              if (hasSwitch)
                Semantics(
                  label: label,
                  toggled: switchValue,
                  child: Switch(
                    value: switchValue,
                    onChanged: onSwitchChanged,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    thumbColor: const WidgetStatePropertyAll(Colors.white),
                    // Design shows the red track with the thumb on the left (off).
                    inactiveTrackColor: const Color(0xFFFF4B4B),
                    activeTrackColor: const Color(0xFF34C759),
                    trackOutlineColor:
                        const WidgetStatePropertyAll(Colors.transparent),
                  ),
                )
              else
                const Icon(
                  Icons.chevron_right,
                  size: 22,
                  color: Color(0xFF8A8A8E),
                ),
            ],
          ),
        ),
      ),
    );
  }
}