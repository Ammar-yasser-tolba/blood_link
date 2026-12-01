import 'package:flutter/material.dart';

import '../../../../core/theme/bl_colors.dart';
import '../../../../core/theme/bl_theme.dart';

/// One volunteer card: circular photo placeholder, name and role.
///
/// No volunteer photo assets exist in the project, so the design's photos are
/// represented by a neutral placeholder (see docs/specs/37_work_as_volunteer.md).
class VolunteerTile extends StatelessWidget {
  final String name;
  final String role;

  const VolunteerTile({
    super.key,
    required this.name,
    required this.role,
  });

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 72),
      padding: const EdgeInsetsDirectional.only(start: 16, end: 16),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(BlTheme.radiusCard),
        border: Border.all(color: c.fieldBorder, width: 1),
      ),
      child: Row(
        children: <Widget>[
          Semantics(
            label: '$name photo placeholder',
            child: CircleAvatar(
              radius: 24,
              backgroundColor: c.field,
              child: Icon(
                Icons.person_outline,
                size: 24,
                color: c.hint,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: tt.titleSmall?.copyWith(
                    color: c.ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  role,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: tt.bodySmall?.copyWith(color: c.hint),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
