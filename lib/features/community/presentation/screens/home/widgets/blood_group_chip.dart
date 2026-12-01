import 'package:flutter/material.dart';

import '../../../../../../core/theme/bl_colors.dart';
import '../../../../../../core/theme/bl_theme.dart';
import '../../../../../donors/presentation/widgets/blood_drop.dart';

/// Blood-group chip: a small rounded tile holding the drop icon with the
/// group label forced LTR (B+ never flips in Arabic).
class BloodGroupChip extends StatelessWidget {
  const BloodGroupChip({super.key, required this.label, this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;

    return Material(
      color: c.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(BlTheme.radiusChip),
        side: BorderSide(color: c.fieldBorder),
      ),
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Center(
            child: BloodDrop(
              width: 22,
              height: 28,
              color: c.crimson,
              label: label,
              labelStyle: tt.labelSmall?.copyWith(
                color: c.onPrimary,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
