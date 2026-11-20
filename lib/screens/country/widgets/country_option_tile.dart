import 'package:flutter/material.dart';

import '../../../core/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';

/// One selectable country row: radio mark + label.
///
/// The selected state is local UI state only; no app state or backend is used.
class CountryOptionTile extends StatelessWidget {
  const CountryOptionTile({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: AppSpacing.countryRowHeight,
          child: Padding(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AppSpacing.screenPadding,
            ),
            child: Row(
              children: <Widget>[
                _RadioMark(selected: selected),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(label, style: AppTextStyles.countryOption),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RadioMark extends StatelessWidget {
  const _RadioMark({required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context) {
    if (!selected) {
      return Container(
        width: 16,
        height: 16,
        decoration: BoxDecoration(
          color: AppColors.background,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.black, width: 1),
        ),
      );
    }

    return Container(
      width: 16,
      height: 16,
      decoration: const BoxDecoration(
        color: AppColors.primary,
        shape: BoxShape.circle,
      ),
      child: const Center(
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.background,
            shape: BoxShape.circle,
          ),
          child: SizedBox(
            width: 12,
            height: 12,
            child: Center(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                ),
                child: SizedBox(width: 10, height: 10),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
