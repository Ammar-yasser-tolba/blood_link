import 'package:flutter/material.dart';

import '../core/constants/app_spacing.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_text_styles.dart';

/// A labelled, tappable field with a trailing icon (date picker etc.).
class AppPickerField extends StatelessWidget {
  const AppPickerField({
    super.key,
    required this.label,
    required this.hint,
    required this.icon,
    this.value,
    this.onTap,
  });

  final String label;
  final String hint;
  final IconData icon;
  final String? value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final bool hasValue = value != null && value!.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(label, style: AppTextStyles.formLabel),
        const SizedBox(height: AppSpacing.profileLabelFieldGap),
        Material(
          color: AppColors.background,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.profileFieldRadius),
            side: const BorderSide(color: AppColors.border),
          ),
          child: InkWell(
            onTap: onTap,
            child: SizedBox(
              height: AppSpacing.profilePickerHeight,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 11),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        hasValue ? value! : hint,
                        style: hasValue
                            ? AppTextStyles.fieldText
                            : AppTextStyles.fieldHint,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Icon(icon, size: 18, color: AppColors.hintSecondary),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
