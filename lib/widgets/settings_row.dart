import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_dimens.dart';
import '../core/app_text_styles.dart';

/// A 48 px settings row with pastel icon bubble and bottom divider.
/// The tap target is present but intentionally has no action in this stage.
class SettingsRow extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color background;
  final IconData? accentIcon;
  final Color accentColor;
  final VoidCallback? onTap;

  const SettingsRow({
    super.key,
    required this.label,
    required this.icon,
    required this.background,
    this.accentIcon,
    this.accentColor = AppColors.primary,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          button: true,
          label: label,
          child: InkWell(
            onTap: onTap ?? () {},
            child: SizedBox(
              height: AppDimens.settingsRowHeight,
              child: Row(
                children: [
                  CircleAvatar(
                    radius: AppDimens.settingsIconSize / 2,
                    backgroundColor: background,
                    child: Icon(
                      icon,
                      size: 18,
                      color: AppColors.subtitle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      label,
                      style: AppTextStyles.listTitle,
                    ),
                  ),
                  if (accentIcon != null)
                    Icon(
                      accentIcon,
                      size: AppDimens.settingsAccentSize,
                      color: accentColor,
                    ),
                ],
              ),
            ),
          ),
        ),
        const Divider(
          height: 1,
          thickness: 1,
          color: AppColors.fieldBorder,
        ),
        const SizedBox(height: AppDimens.settingsRowGap - 1),
      ],
    );
  }
}
