import 'package:flutter/material.dart';

import '../../../../features/requests/data/core/donor_model.dart';
import '../../../../core/theme/bl_colors.dart';
import '../../../../core/theme/bl_theme.dart';
import '../../../../features/community/domain/services/badge_service.dart';
import '../../../account/presentation/widgets/badge_chip.dart';
import '../../../account/presentation/widgets/profile_widgets.dart';
import '../../../../l10n/app_strings.dart';

/// "Select place  •  [city]" row above the donor list.
///
/// The visual row is 22 px high; the tappable area is at least 48 px high.
class DonorPlaceSelector extends StatelessWidget {
  final String place;
  final VoidCallback onTap;

  const DonorPlaceSelector({
    super.key,
    required this.place,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      label: 'Select place, current $place',
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: SizedBox(
            width: double.infinity,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Row(
                children: [
                  Text(
                    t(context, 'Select place'),
                    style: tt.titleSmall?.copyWith(
                      color: c.ink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    Icons.location_on,
                    size: 18,
                    color: c.crimson,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      place,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: tt.titleSmall?.copyWith(
                        color: c.crimson,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Red outlined blood drop with the blood group written inside.
///
/// The design uses a custom blood-bag/drop artwork that is not available as an
/// asset; this painter is the closest reusable stand-in.
class BloodGroupDrop extends StatelessWidget {
  final String bloodGroup;

  /// Optional overrides for designs using a solid drop instead of the old
  /// outlined one, or a different drop size. Defaults keep the Blood Donar
  /// avatar exactly as before.
  final double width;
  final double height;
  final bool filled;
  final Color? color;
  final Color? textColor;
  final double textSize;

  const BloodGroupDrop({
    super.key,
    required this.bloodGroup,
    this.width = 40,
    this.height = 52,
    this.filled = false,
    this.color,
    this.textColor,
    this.textSize = 13,
  });

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final Color dropColor = color ?? c.crimson;
    final Color labelColor = textColor ?? dropColor;
    return SizedBox(
      width: width,
      height: height,
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _BloodDropPainter(
                color: dropColor,
                strokeWidth: 1.6,
                filled: filled,
              ),
            ),
          ),
          Align(
            alignment: const Alignment(0, 0.2),
            child: SizedBox(
              width: width - 6,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Directionality(
                  textDirection: TextDirection.ltr,
                  child: Text(
                    bloodGroup,
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: textSize,
                      height: 1,
                      fontWeight: FontWeight.w700,
                      color: labelColor,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BloodDropPainter extends CustomPainter {
  final Color color;
  final double strokeWidth;
  final bool filled;

  const _BloodDropPainter({
    required this.color,
    required this.strokeWidth,
    this.filled = false,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final width = size.width;
    final height = size.height;
    final inset = strokeWidth / 2;
    final right = width - inset;
    final bottom = height - inset;

    final path = Path()
      ..moveTo(width / 2, inset)
      ..cubicTo(width * 0.82, height * 0.30, right, height * 0.54, right,
          height * 0.68)
      ..cubicTo(right, height * 0.88, width * 0.73, bottom, width / 2, bottom)
      ..cubicTo(width * 0.27, bottom, inset, height * 0.88, inset,
          height * 0.68)
      ..cubicTo(inset, height * 0.54, width * 0.18, height * 0.30, width / 2,
          inset)
      ..close();

    final paint = Paint()
      ..color = color
      ..style = filled ? PaintingStyle.fill : PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _BloodDropPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.filled != filled;
  }
}

/// One donor card: blood-group avatar, name and phone number.
class BloodDonorCard extends StatelessWidget {
  final DonorModel donor;
  final VoidCallback? onTap;

  const BloodDonorCard({super.key, required this.donor, this.onTap});

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    final radius = BorderRadius.circular(BlTheme.radiusCard);

    return Semantics(
      button: onTap != null,
      label:
          '${donor.name}, ${donor.bloodGroup} blood, ${donor.phoneNumber}',
      excludeSemantics: true,
      child: Material(
        color: c.surface,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: c.fieldBorder),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 72),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 12,
              ),
              child: Row(
                children: [
                  ProfileAvatar(
                    size: 44,
                    child: BloodGroupDrop(bloodGroup: donor.bloodGroup),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                donor.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: tt.titleSmall?.copyWith(
                                  color: c.ink,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            // Verified donor mark + highest badge level,
                            // both driven by the real donationCount.
                            if (donor.isVerified) ...<Widget>[
                              const SizedBox(width: 4),
                              const VerifiedMark(),
                            ],
                            if (BadgeService.topLevelFor(
                                    donor.donationCount) !=
                                null) ...<Widget>[
                              const SizedBox(width: 4),
                              Icon(
                                BadgeService.topLevelFor(
                                        donor.donationCount)!
                                    .icon,
                                size: 15,
                                color: c.badgeInfoFg,
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(
                              Icons.phone_outlined,
                              size: 15,
                              color: c.crimson,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                donor.phoneNumber,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: tt.bodySmall?.copyWith(
                                  color: c.inkMuted,
                                ),
                              ),
                            ),
                          ],
                        ),
                        // F17: declared availability schedule, with a
                        // live "available now" dot when it matches.
                        if (donor.availableDays.isNotEmpty ||
                            donor.availableFrom != null ||
                            donor.availableTo != null) ...<Widget>[
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Icon(
                                Icons.schedule,
                                size: 13,
                                color: donor.isAvailableAt(DateTime.now())
                                    ? c.success
                                    : c.hint,
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  _availabilityLabel(context, donor),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: tt.bodySmall?.copyWith(
                                    color: c.hint,
                                    fontSize: 11,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Floating "B+ Blood" filter pill. The transparent padding keeps the tap
/// target at 48 px while the visible pill stays 36 px high.
class BloodFilterChip extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const BloodFilterChip({
    super.key,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    final radius = BorderRadius.circular(BlTheme.radiusButton);

    return Semantics(
      button: true,
      label: 'Filter by blood group, $label',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Container(
            constraints: const BoxConstraints(minHeight: 36),
            padding: const EdgeInsets.symmetric(
              horizontal: 14,
            ),
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: radius,
              border: Border.all(color: c.crimson),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: c.shadow,
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: Text(
                    label,
                    style: tt.labelLarge?.copyWith(
                      color: c.crimson,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Icon(
                  Icons.keyboard_arrow_down,
                  size: 18,
                  color: c.crimson,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Compact localized availability summary for a donor card (F17):
/// "Sat, Sun • 09:00–18:00" / "Every day • All day".
String _availabilityLabel(BuildContext context, DonorModel donor) {
  const List<String> dayKeys = <String>[
    'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun',
  ];
  // Firestore data is untrusted: drop any day outside 1..7 before
  // indexing dayKeys — a corrupt value must never crash the card.
  final List<int> days = donor.availableDays
      .where((int d) => d >= 1 && d <= 7)
      .toList(growable: false);
  final String daysLabel = days.isEmpty
      ? t(context, 'Every day')
      : days.map((int d) => t(context, dayKeys[d - 1])).join(', ');
  final String? from = donor.availableFrom;
  final String? to = donor.availableTo;
  // Only ONE bound set is NOT "all day" — show the real bound instead
  // of lying about the schedule. Equal bounds mean all-day in
  // DonorModel.isAvailableAt — mirror that here instead of rendering
  // a meaningless "09:00–09:00".
  final String times = from != null && to != null
      ? (from == to
          ? t(context, 'All day')
          : '$from–$to')
      : (from ?? to ?? t(context, 'All day'));
  return '$daysLabel • $times';
}
