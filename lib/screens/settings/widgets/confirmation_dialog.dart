import 'package:flutter/material.dart';

import '../../../core/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';

/// White confirmation panel used by the Settings overlays.
///
/// The left action is outlined and the right action is solid red, exactly as
/// shown in the designs. Both callbacks are optional UI-only hooks.
class SettingsConfirmationDialog extends StatelessWidget {
  const SettingsConfirmationDialog({
    super.key,
    required this.title,
    required this.message,
    required this.leftLabel,
    this.rightLabel,
    this.onLeft,
    this.onRight,
    this.titleStyle,
  });

  final String title;
  final String message;
  final String leftLabel;

  /// When null the dialog shows a single full-width primary action
  /// ([leftLabel]) — used for informational notices.
  final String? rightLabel;
  final VoidCallback? onLeft;
  final VoidCallback? onRight;
  final TextStyle? titleStyle;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: AppSpacing.dialogWidth),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(AppSpacing.dialogRadius),
        ),
        padding: const EdgeInsetsDirectional.only(
          start: AppSpacing.settingsRowInset,
          end: AppSpacing.settingsRowInset,
          top: AppSpacing.dialogTitleTopGap,
          bottom: AppSpacing.dialogBottomPadding,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              title,
              textAlign: TextAlign.center,
              style: titleStyle ?? AppTextStyles.dialogTitle,
            ),
            const SizedBox(height: AppSpacing.dialogMessageTopGap),
            Text(
              message,
              textAlign: TextAlign.center,
              style: AppTextStyles.dialogMessage,
            ),
            const SizedBox(height: AppSpacing.dialogButtonTopGap),
            if (rightLabel == null)
              SizedBox(
                height: AppSpacing.dialogButtonHeight,
                child: ElevatedButton(
                  onPressed: onLeft ?? () {},
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(
                        AppSpacing.profileFieldRadius,
                      ),
                    ),
                  ),
                  child: Text(leftLabel, style: AppTextStyles.primaryButton),
                ),
              )
            else
            Row(
              children: <Widget>[
                Expanded(
                  child: SizedBox(
                    height: AppSpacing.dialogButtonHeight,
                    child: OutlinedButton(
                      onPressed: onLeft ?? () {},
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        side: const BorderSide(
                          color: AppColors.primary,
                          width: 2,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                            AppSpacing.profileFieldRadius,
                          ),
                        ),
                      ),
                      child: Text(leftLabel, style: AppTextStyles.dialogButton),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.dialogButtonGap),
                Expanded(
                  child: SizedBox(
                    height: AppSpacing.dialogButtonHeight,
                    child: ElevatedButton(
                      onPressed: onRight ?? () {},
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                            AppSpacing.profileFieldRadius,
                          ),
                        ),
                      ),
                      child: Text(rightLabel!, style: AppTextStyles.primaryButton),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
