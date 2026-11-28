import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_sizes.dart';
import '../core/app_text_styles.dart';
import '../core/donor_model.dart';
import 'profile_widgets.dart';
import '../l10n/app_strings.dart';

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
              constraints: const BoxConstraints(
                minHeight: AppSizes.bloodDonorPlaceMinHeight,
              ),
              child: Row(
                children: [
                  Text(t(context, 'Select place'), style: AppTextStyles.listHeader),
                  const SizedBox(width: 8),
                  const Icon(
                    Icons.location_on,
                    size: 18,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      place,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.listHeaderValue,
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
  final Color color;
  final Color textColor;
  final double textSize;

  const BloodGroupDrop({
    super.key,
    required this.bloodGroup,
    this.width = AppSizes.bloodDonorDropWidth,
    this.height = AppSizes.bloodDonorDropHeight,
    this.filled = false,
    this.color = AppColors.primary,
    this.textColor = AppColors.primary,
    this.textSize = AppSizes.bloodDonorDropTextSize,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _BloodDropPainter(
                color: color,
                strokeWidth: AppSizes.bloodDonorDropStrokeWidth,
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
                      color: textColor,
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
    final radius = BorderRadius.circular(AppSizes.bloodDonorCardRadius);

    return Semantics(
      button: onTap != null,
      label:
          '${donor.name}, ${donor.bloodGroup} blood, ${donor.phoneNumber}',
      excludeSemantics: true,
      child: Material(
        color: Colors.white,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: const BorderSide(color: AppColors.fieldBorder),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppSizes.bloodDonorCardMinHeight,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSizes.bloodDonorCardHorizontalPadding,
                vertical: AppSizes.bloodDonorCardVerticalPadding,
              ),
              child: Row(
                children: [
                  ProfileAvatar(
                    size: AppSizes.bloodDonorAvatarSize,
                    child: BloodGroupDrop(bloodGroup: donor.bloodGroup),
                  ),
                  const SizedBox(width: AppSizes.bloodDonorAvatarTextGap),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          donor.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.donorName,
                        ),
                        const SizedBox(
                          height: AppSizes.bloodDonorNamePhoneGap,
                        ),
                        Row(
                          children: [
                            const Icon(
                              Icons.phone_outlined,
                              size: AppSizes.bloodDonorPhoneIconSize,
                              color: AppColors.primary,
                            ),
                            const SizedBox(
                              width: AppSizes.bloodDonorPhoneIconGap,
                            ),
                            Flexible(
                              child: Text(
                                donor.phoneNumber,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.donorPhone,
                              ),
                            ),
                          ],
                        ),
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
    final radius = BorderRadius.circular(AppSizes.bloodDonorFilterRadius);

    return Semantics(
      button: true,
      label: 'Filter by blood group, $label',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            vertical: AppSizes.bloodDonorFilterTapPadding,
          ),
          child: Container(
            height: AppSizes.bloodDonorFilterHeight,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSizes.bloodDonorFilterHorizontalPadding,
            ),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: radius,
              border: Border.all(color: AppColors.primary),
              boxShadow: const [
                BoxShadow(
                  color: AppColors.cardShadow,
                  blurRadius: 12,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: Text(label, style: AppTextStyles.filterLabel),
                ),
                const SizedBox(width: AppSizes.bloodDonorFilterTextGap),
                const Icon(
                  Icons.keyboard_arrow_down,
                  size: 18,
                  color: AppColors.primary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
