import 'package:flutter/material.dart';

import '../../../core/theme/bl_colors.dart';
import '../../l10n/app_strings.dart';

/// One selectable option row: radio mark + label.
///
/// The selected state is local UI state only; no app state or backend is used.
class OptionTile extends StatelessWidget {
  const OptionTile({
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
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    // Option values are stored in English ('Cairo', 'Male') but the map
    // carries Arabic display names — show the localized label while the
    // stored value stays untouched.
    final String display = t(context, label);
    return Semantics(
      button: true,
      selected: selected,
      label: display,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Padding(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: 20,
              vertical: 8,
            ),
            child: Row(
              children: <Widget>[
                _RadioMark(selected: selected),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    display,
                    style: tt.bodyLarge?.copyWith(color: c.ink),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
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
    final BlColors c = context.bl;
    if (!selected) {
      return Container(
        width: 18,
        height: 18,
        decoration: BoxDecoration(
          color: c.surface,
          shape: BoxShape.circle,
          border: Border.all(color: c.hint, width: 1.5),
        ),
      );
    }

    return Container(
      width: 18,
      height: 18,
      decoration: BoxDecoration(
        color: c.crimson,
        shape: BoxShape.circle,
      ),
      child: Center(
        child: Icon(
          Icons.check,
          size: 12,
          color: c.onPrimary,
        ),
      ),
    );
  }
}
