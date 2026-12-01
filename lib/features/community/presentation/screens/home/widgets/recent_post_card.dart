import 'package:flutter/material.dart';

import '../../../../../../core/theme/bl_colors.dart';
import '../../../../../../core/theme/bl_theme.dart';
import '../../../../../../l10n/app_strings.dart';
import '../../../../../requests/data/models/blood_request_model.dart';
import '../../../../../donors/presentation/widgets/blood_drop.dart';

/// Compact "Recent posts" tile (design 14.1 scrolled): tag chips on top,
/// blood-group drop, request title (2 lines) and a hospital · city · time
/// meta line. Requests have no photo, so the header area shows the themed
/// drop artwork instead of an image.
class RecentPostCard extends StatelessWidget {
  const RecentPostCard({
    super.key,
    required this.request,
    required this.languageCode,
    this.onTap,
  });

  final BloodRequestModel request;
  final String languageCode;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;

    final List<String> metaParts = <String>[
      request.hospitalName ?? '',
      request.city ?? '',
      request.dateLabel(languageCode) ?? '',
    ].where((String s) => s.isNotEmpty).toList(growable: false);

    return Material(
      color: c.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(BlTheme.radiusCard),
        side: BorderSide(color: c.fieldBorder),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              // ----- Tag chips + group drop -----
              Row(
                children: <Widget>[
                  Expanded(
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: <Widget>[
                        for (final String tag in request.tags.take(2))
                          // Stored tags already carry '#' from the
                          // create form — don't double it, but tolerate
                          // legacy bare tags.
                          _TagChip(
                              label: tag.startsWith('#')
                                  ? tag
                                  : '#$tag'),
                        if (request.isUrgent)
                          _TagChip(label: '#${t(context, 'URGENT')}'),
                        if (request.isHospital)
                          _TagChip(label: '#${t(context, 'HOSPITAL')}'),
                      ],
                    ),
                  ),
                  BloodDrop(
                    width: 18,
                    height: 24,
                    color: c.crimson,
                    label: request.bloodType,
                    labelStyle: tt.labelSmall?.copyWith(
                      color: c.onPrimary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              // ----- Title -----
              Text(
                request.title,
                style: tt.titleSmall?.copyWith(
                  color: c.ink,
                  fontWeight: FontWeight.w700,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const Spacer(),
              if (metaParts.isNotEmpty) ...<Widget>[
                const SizedBox(height: 6),
                Text(
                  metaParts.join(' · '),
                  style: tt.bodySmall?.copyWith(color: c.hint),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Small hashtag chip shown on post cards.
class _TagChip extends StatelessWidget {
  const _TagChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: c.badgeInfoBg,
        borderRadius: BorderRadius.circular(BlTheme.radiusBadge),
      ),
      child: Text(
        label.toUpperCase(),
        style: tt.labelSmall?.copyWith(
          color: c.badgeInfoFg,
          fontWeight: FontWeight.w700,
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}
