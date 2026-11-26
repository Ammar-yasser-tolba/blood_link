import 'package:flutter/material.dart';

import '../../../core/constants/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import 'settings_row.dart';
import '../../../l10n/app_strings.dart';

/// Scrollable Settings page content shared by the confirmation overlays.
///
/// UI only: callbacks are optional so navigation/actions can be attached later.
class SettingsPageContent extends StatelessWidget {
  const SettingsPageContent({
    super.key,
    this.onBack,
    this.onLanguageTap,
    this.onCountryTap,
    this.onMoodTap,
    this.onShareAppTap,
    this.onDeleteAccountTap,
    this.onLogoutTap,
  });

  final VoidCallback? onBack;
  final VoidCallback? onLanguageTap;
  final VoidCallback? onCountryTap;
  final VoidCallback? onMoodTap;
  final VoidCallback? onShareAppTap;
  final VoidCallback? onDeleteAccountTap;
  final VoidCallback? onLogoutTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SizedBox(
          height: AppSpacing.settingsTopBarHeight,
          child: Stack(
            alignment: AlignmentDirectional.center,
            children: <Widget>[
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Semantics(
                  button: true,
                  label: t(context, 'Back'),
                  child: IconButton(
                    onPressed: onBack ?? () {},
                    icon: const Icon(Icons.arrow_back_ios_new, size: 20),
                    tooltip: t(context, 'Back'),
                  ),
                ),
              ),
              Text(t(context, 'Settings'), style: AppTextStyles.settingsTitle),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.settingsRowInset),
        SettingsRow(label: t(context, 'Language'), onTap: onLanguageTap),
        SettingsRow(label: t(context, 'Country'), onTap: onCountryTap),
        SettingsRow(
          label: t(context, 'Mood'),
          onTap: onMoodTap,
          trailing: IgnorePointer(
            child: Switch(value: true, onChanged: null),
          ),
        ),
        const SizedBox(height: AppSpacing.settingsSectionGap),
        SettingsRow(label: t(context, 'Share App'), onTap: onShareAppTap),
        SettingsRow(label: t(context, 'Delete Account'), onTap: onDeleteAccountTap),
        SettingsRow(label: t(context, 'Logout'), onTap: onLogoutTap, showDivider: false),
      ],
    );
  }
}
