import 'package:flutter/material.dart';

import '../core/constants/app_spacing.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_text_styles.dart';
import '../l10n/app_strings.dart';

/// The rounded search field that straddles the peach header.
class AppSearchField extends StatelessWidget {
  const AppSearchField({super.key, this.onChanged, this.onSubmitted});

  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: AppSpacing.searchHeight,
      child: TextField(
        onChanged: onChanged,
        onSubmitted: onSubmitted,
        textInputAction: TextInputAction.search,
        textAlignVertical: TextAlignVertical.center,
        style: AppTextStyles.searchInput,
        cursorColor: AppColors.primary,
        decoration: InputDecoration(
          hintText: t(context, 'Search Blood'),
          hintStyle: AppTextStyles.searchHint,
          prefixIcon: const Padding(
            padding: EdgeInsetsDirectional.only(start: 15, end: 12),
            child: Icon(
              Icons.search_rounded,
              size: 22,
              color: AppColors.hintSecondary,
            ),
          ),
          prefixIconConstraints: const BoxConstraints(
            minWidth: 49,
            minHeight: AppSpacing.searchHeight,
          ),
          contentPadding: const EdgeInsetsDirectional.only(end: 16),
          isDense: true,
          filled: true,
          fillColor: AppColors.background,
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: AppColors.border),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: AppColors.primary),
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: AppColors.border),
          ),
        ),
      ),
    );
  }
}
