import 'package:flutter/material.dart';

import '../../../core/constants/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';

/// One tappable row on the Settings page.
///
/// UI only: [onTap] is optional so navigation/actions can be attached later.
class SettingsRow extends StatelessWidget {
  const SettingsRow({
    super.key,
    required this.label,
    this.onTap,
    this.trailing,
    this.showDivider = true,
  });

  final String label;
  final VoidCallback? onTap;
  final Widget? trailing;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Semantics(
          button: true,
          label: label,
          child: SizedBox(
            height: AppSpacing.settingsRowHeight,
            child: InkWell(
              onTap: onTap ?? () {},
              child: Padding(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: AppSpacing.settingsRowInset,
                ),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(label, style: AppTextStyles.settingsRowLabel),
                    ),
                    ?trailing,
                  ],
                ),
              ),
            ),
          ),
        ),
        if (showDivider)
          const Padding(
            padding: EdgeInsetsDirectional.symmetric(
              horizontal: AppSpacing.settingsRowInset,
            ),
            child: Divider(height: 1, thickness: 1),
          ),
      ],
    );
  }
}
