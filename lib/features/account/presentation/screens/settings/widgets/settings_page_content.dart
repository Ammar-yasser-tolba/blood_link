import 'package:flutter/material.dart';

import '../../../../../../core/theme/bl_colors.dart';
import '../../../../../../l10n/app_strings.dart';
import 'settings_row.dart';

/// Scrollable Settings page content shared by the confirmation overlays.
///
/// UI only: callbacks are optional so navigation/actions can be attached later.
class SettingsPageContent extends StatelessWidget {
  const SettingsPageContent({
    super.key,
    this.onBack,
    this.onLanguageTap,
    this.onGovernorateTap,
    this.onShareAppTap,
    this.onDeleteAccountTap,
    this.onLogoutTap,
  });

  final VoidCallback? onBack;
  final VoidCallback? onLanguageTap;
  final VoidCallback? onGovernorateTap;
  final VoidCallback? onShareAppTap;
  final VoidCallback? onDeleteAccountTap;
  final VoidCallback? onLogoutTap;

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    final bool rtl = Directionality.of(context) == TextDirection.rtl;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SizedBox(
          height: 56,
          child: Stack(
            alignment: AlignmentDirectional.center,
            children: <Widget>[
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Padding(
                  padding: const EdgeInsetsDirectional.only(start: 8),
                  child: Semantics(
                    button: true,
                    label: t(context, 'Back'),
                    child: InkWell(
                      onTap: onBack ?? () {},
                      borderRadius: BorderRadius.circular(24),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Icon(
                          rtl
                              ? Icons.chevron_right_rounded
                              : Icons.chevron_left_rounded,
                          size: 22,
                          color: c.ink,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Text(
                t(context, 'Settings'),
                style: tt.titleMedium?.copyWith(
                  color: c.ink,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        SettingsRow(label: t(context, 'Language'), onTap: onLanguageTap),
        SettingsRow(label: t(context, 'Governorate'), onTap: onGovernorateTap),
        const SizedBox(height: 16),
        SettingsRow(label: t(context, 'Share App'), onTap: onShareAppTap),
        SettingsRow(
          label: t(context, 'Delete Account'),
          onTap: onDeleteAccountTap,
        ),
        SettingsRow(
          label: t(context, 'Logout'),
          onTap: onLogoutTap,
          showDivider: false,
        ),
      ],
    );
  }
}
