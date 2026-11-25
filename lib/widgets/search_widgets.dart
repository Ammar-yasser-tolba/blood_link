import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_sizes.dart';
import '../core/app_text_styles.dart';
import '../core/donor_model.dart';
import 'blood_donor_widgets.dart';
import '../l10n/app_strings.dart';

/// One bordered blood-group tile containing a filled red drop.
class SearchBloodGroupChip extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  final double width;
  final double height;

  const SearchBloodGroupChip({
    super.key,
    required this.label,
    required this.onTap,
    this.width = AppSizes.searchChipWidth,
    this.height = AppSizes.searchChipHeight,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '${t(context, 'Blood group')} $label',
      child: SizedBox(
        width: width,
        height: height,
        child: Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppSizes.searchChipRadius),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(AppSizes.searchChipRadius),
            child: Center(
              child: BloodGroupDrop(
                bloodGroup: label,
                width: AppSizes.searchChipDropWidth,
                height: AppSizes.searchChipDropHeight,
                filled: true,
                textColor: Colors.white,
                textSize: AppSizes.searchChipDropTextSize,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Pale-red pill used by the "Best Tags" row.
class SearchTagChip extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const SearchTagChip({super.key, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    // The visible pill is 33 px; transparent padding keeps the tap target 48.
    final verticalPadding =
        (AppSizes.bloodDonorPlaceMinHeight - AppSizes.searchTagHeight) / 2;

    return Semantics(
      button: true,
      label: '${t(context, 'Tag')} $label',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppSizes.searchTagRadius),
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: verticalPadding),
            child: Container(
              height: AppSizes.searchTagHeight,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSizes.searchTagHorizontalPadding,
              ),
              decoration: BoxDecoration(
                color: AppColors.searchTagBackground,
                borderRadius: BorderRadius.circular(AppSizes.searchTagRadius),
              ),
              alignment: Alignment.center,
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.searchTagLabel,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Blood-request row under "Recent Blood Request".
class SearchRequestCard extends StatelessWidget {
  final String title;
  final String hospital;
  final String date;
  final VoidCallback onTap;

  const SearchRequestCard({
    super.key,
    required this.title,
    required this.hospital,
    required this.date,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppSizes.searchCardRadius);

    return Semantics(
      button: true,
      label: title,
      child: Material(
        color: Colors.white,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: const BorderSide(color: AppColors.formBorder),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: SizedBox(
            height: AppSizes.searchCardHeight,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSizes.searchCardHorizontalPadding,
                vertical: AppSizes.searchCardVerticalPadding,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  BloodGroupDrop(
                    bloodGroup: 'B+',
                    width: AppSizes.searchCardAvatarSize,
                    height: AppSizes.searchCardAvatarSize,
                    filled: true,
                    textColor: Colors.white,
                  ),
                  const SizedBox(width: AppSizes.searchCardAvatarTextGap),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.searchCardTitle,
                        ),
                        const SizedBox(height: AppSizes.searchCardTextGap),
                        _MetaRow(
                          icon: Icons.local_hospital_outlined,
                          text: hospital,
                        ),
                        const SizedBox(height: AppSizes.searchCardMetaGap),
                        _MetaRow(
                          icon: Icons.calendar_month_outlined,
                          text: date,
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

class _MetaRow extends StatelessWidget {
  final IconData icon;
  final String text;

  const _MetaRow({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(
          icon,
          size: AppSizes.searchCardMetaIconSize,
          color: AppColors.primary,
        ),
        const SizedBox(width: AppSizes.searchCardMetaIconTextGap),
        Flexible(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.searchCardMeta,
          ),
        ),
      ],
    );
  }
}

/// Donor row under "Recent Blood Donor" with a solid B+ drop instead of the
/// pale circular avatar used by the older Blood Donar list.
class SearchDonorCard extends StatelessWidget {
  final DonorModel donor;
  final VoidCallback onTap;

  const SearchDonorCard({super.key, required this.donor, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppSizes.searchCardRadius);

    return Semantics(
      button: true,
      label: '${donor.name}, ${donor.bloodGroup}, ${donor.phoneNumber}',
      child: Material(
        color: Colors.white,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: const BorderSide(color: AppColors.formBorder),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: SizedBox(
            height: AppSizes.searchDonorCardHeight,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSizes.searchCardHorizontalPadding,
              ),
              child: Row(
                children: [
                  BloodGroupDrop(
                    bloodGroup: donor.bloodGroup,
                    width: AppSizes.searchCardAvatarSize,
                    height: AppSizes.searchCardAvatarSize,
                    filled: true,
                    textColor: Colors.white,
                  ),
                  const SizedBox(width: AppSizes.searchCardAvatarTextGap),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          donor.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.searchCardTitle,
                        ),
                        const SizedBox(height: AppSizes.searchCardMetaGap),
                        Row(
                          children: [
                            const Icon(
                              Icons.phone_outlined,
                              size: AppSizes.searchCardMetaIconSize,
                              color: AppColors.primary,
                            ),
                            const SizedBox(
                              width: AppSizes.searchCardMetaIconTextGap,
                            ),
                            Flexible(
                              child: Text(
                                donor.phoneNumber,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.searchPhone,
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

/// Home / Search / More bar. Item 1 (Search) is selected in this design.
class SearchBottomNav extends StatelessWidget {
  final VoidCallback onHomeTap;
  final VoidCallback onSearchTap;
  final VoidCallback onMoreTap;

  const SearchBottomNav({
    super.key,
    required this.onHomeTap,
    required this.onSearchTap,
    required this.onMoreTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: AppSizes.searchBottomNavHeight,
      color: Colors.white,
      child: Row(
        children: [
          _NavItem(
            icon: Icons.home_outlined,
            label: t(context, 'Home'),
            selected: false,
            onTap: onHomeTap,
          ),
          _NavItem(
            icon: Icons.search,
            label: t(context, 'Search'),
            selected: true,
            onTap: onSearchTap,
          ),
          _NavItem(
            icon: Icons.grid_view,
            label: t(context, 'More'),
            selected: false,
            onTap: onMoreTap,
          ),
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.primary : AppColors.searchNavInactive;

    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        child: Material(
          color: Colors.white,
          child: InkWell(
            onTap: onTap,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: AppSizes.searchBottomNavIconSize, color: color),
                const SizedBox(height: AppSizes.searchBottomNavIconLabelGap),
                Text(
                  label,
                  style: AppTextStyles.searchNavLabel.copyWith(color: color),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
