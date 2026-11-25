import 'package:flutter/material.dart';

import '../core/constants/app_spacing.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_text_styles.dart';

/// A labelled dropdown used by the profile setup forms.
///
/// Implemented with [PopupMenuButton] so it always opens, shows the options
/// and commits the chosen value through [onChanged].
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
    final bool hasValue = value != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(label, style: AppTextStyles.formLabel),
        const SizedBox(height: AppSpacing.profileLabelFieldGap),
        PopupMenuButton<T>(
          tooltip: '',
          enabled: items.isNotEmpty,
          initialValue: value,
          position: PopupMenuPosition.under,
          offset: const Offset(0, 4),
          color: AppColors.background,
          elevation: 3,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.profileFieldRadius),
          ),
          onSelected: (T item) => onChanged?.call(item),
          itemBuilder: (context) {
            return [
              for (final T item in items)
                PopupMenuItem<T>(
                  value: item,
                  child: Text(
                    item.toString(),
                    style: AppTextStyles.fieldText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ];
          },
          child: Container(
            height: AppSpacing.profilePickerHeight,
            padding: const EdgeInsets.symmetric(horizontal: 11),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(
                AppSpacing.profileFieldRadius,
              ),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    hasValue ? value.toString() : hint,
                    style: hasValue
                        ? AppTextStyles.fieldText
                        : AppTextStyles.fieldHint,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const Icon(
                  Icons.arrow_drop_down,
                  size: 24,
                  color: AppColors.hintSecondary,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
