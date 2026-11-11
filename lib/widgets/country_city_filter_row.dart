import 'package:flutter/material.dart';
import '../core/app_colors.dart';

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

  static const Color _fillColor = Color(0xFFF5F5F8);

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _FilterDropdownBox(
            label: 'Country',
            value: country,
            onTap: onCountryTap,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _FilterDropdownBox(
            label: 'City',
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w400,
            color: AppColors.text,
          ),
        ),
        const SizedBox(height: 8),
        Material(
          color: CountryCityFilterRow._fillColor,
          borderRadius: BorderRadius.circular(6),
          child: InkWell(
            borderRadius: BorderRadius.circular(6),
            onTap: onTap ?? () {},
            child: Container(
              height: 44,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      value,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w400,
                        color: AppColors.text,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const Icon(
                    Icons.keyboard_arrow_down,
                    size: 20,
                    color: AppColors.text,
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
