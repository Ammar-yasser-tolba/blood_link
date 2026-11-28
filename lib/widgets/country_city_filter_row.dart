import 'package:flutter/material.dart';

import '../core/theme/bl_colors.dart';
import '../core/theme/bl_theme.dart';
import '../l10n/app_strings.dart';

/// Two-column Country and City dropdown filter row.
class CountryCityFilterRow extends StatelessWidget {
  final String country;
  final String city;
  final VoidCallback? onCountryTap;
  final VoidCallback? onCityTap;

  const CountryCityFilterRow({
    super.key,
    required this.country,
    required this.city,
    this.onCountryTap,
    this.onCityTap,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _FilterDropdownBox(
            label: t(context, 'Country'),
            value: country,
            onTap: onCountryTap,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _FilterDropdownBox(
            label: t(context, 'City'),
            value: city,
            onTap: onCityTap,
          ),
        ),
      ],
    );
  }
}

class _FilterDropdownBox extends StatelessWidget {
  final String label;
  final String value;
  final VoidCallback? onTap;

  const _FilterDropdownBox({
    required this.label,
    required this.value,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: tt.labelMedium?.copyWith(color: c.inkMuted),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 6),
        Material(
          color: c.field,
          borderRadius: BorderRadius.circular(BlTheme.radiusField),
          child: InkWell(
            borderRadius: BorderRadius.circular(BlTheme.radiusField),
            onTap: onTap,
            child: Container(
              constraints: const BoxConstraints(minHeight: 48),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      value,
                      style: tt.bodyMedium?.copyWith(color: c.ink),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Icon(
                    Icons.keyboard_arrow_down,
                    size: 20,
                    color: c.hint,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
