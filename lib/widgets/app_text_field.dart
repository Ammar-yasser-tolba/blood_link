import 'package:flutter/material.dart';

import '../core/constants/app_spacing.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_text_styles.dart';

/// A labelled text field used by the profile setup forms.
class AppTextField extends StatelessWidget {
  const AppTextField({
    super.key,
    required this.label,
    required this.hint,
    this.initialValue,
    this.onChanged,
    this.keyboardType,
    this.textInputAction,
    this.height = AppSpacing.profileFieldHeight,
    this.maxLines = 1,
    this.errorText,
  });

  final String label;
  final String hint;
  final String? initialValue;
  final ValueChanged<String>? onChanged;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final double height;
  final int? maxLines;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final bool isMultiline = maxLines == null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(label, style: AppTextStyles.formLabel),
        const SizedBox(height: AppSpacing.profileLabelFieldGap),
        SizedBox(
          height: height,
          child: TextFormField(
            initialValue: initialValue,
            onChanged: onChanged,
            keyboardType: keyboardType,
            textInputAction: textInputAction,
            maxLines: maxLines,
            minLines: isMultiline ? null : 1,
            expands: isMultiline,
            textAlignVertical: isMultiline
                ? TextAlignVertical.top
                : TextAlignVertical.center,
            style: AppTextStyles.fieldText,
            cursorColor: AppColors.primary,
            decoration: InputDecoration(
              hintText: hint,
              errorText: errorText,
              hintStyle: AppTextStyles.fieldHint,
              contentPadding: EdgeInsets.symmetric(
                horizontal: 11,
                vertical: isMultiline ? 11 : 0,
              ),
              isDense: true,
              filled: true,
              fillColor: AppColors.background,
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(
                  AppSpacing.profileFieldRadius,
                ),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(
                  AppSpacing.profileFieldRadius,
                ),
                borderSide: const BorderSide(color: AppColors.primary),
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(
                  AppSpacing.profileFieldRadius,
                ),
                borderSide: const BorderSide(color: AppColors.border),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
