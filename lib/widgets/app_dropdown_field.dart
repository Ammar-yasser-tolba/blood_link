import 'package:flutter/material.dart';

import '../core/constants/app_spacing.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_text_styles.dart';

/// A labelled dropdown used by the profile setup forms.
class AppDropdownField<T> extends StatelessWidget {
  const AppDropdownField({
    super.key,
    required this.label,
    required this.hint,
    required this.items,
    this.value,
    this.onChanged,
  });

  final String label;
  final String hint;
  final List<T> items;
  final T? value;
  final ValueChanged<T?>? onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(label, style: AppTextStyles.formLabel),
        const SizedBox(height: AppSpacing.profileLabelFieldGap),
        SizedBox(
          height: AppSpacing.profilePickerHeight,
          child: DropdownButtonFormField<T>(
            initialValue: value,
            isExpanded: true,
            hint: Text(hint, style: AppTextStyles.fieldHint),
            items: items.map((T item) {
              return DropdownMenuItem<T>(
                value: item,
                child: Text(
                  item.toString(),
                  style: AppTextStyles.fieldText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              );
            }).toList(),
            onChanged: onChanged,
            icon: const Icon(
              Icons.arrow_drop_down,
              size: 24,
              color: AppColors.hintSecondary,
            ),
            style: AppTextStyles.fieldText,
            dropdownColor: AppColors.background,
            borderRadius: BorderRadius.circular(AppSpacing.profileFieldRadius),
            decoration: InputDecoration(
              contentPadding: const EdgeInsets.symmetric(horizontal: 11),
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
