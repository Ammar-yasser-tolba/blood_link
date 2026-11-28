import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_sizes.dart';
import '../core/app_text_styles.dart';
import '../l10n/app_strings.dart';
import 'profile_widgets.dart';

/// Centered identity block of the profile details screen: avatar, name, blood
/// group and the two action buttons.
class ProfileDetailsHeader extends StatelessWidget {
  final String name;
  final String bloodGroup;
  final VoidCallback onChat;
  final VoidCallback? onCall;

  /// Optional avatar widget (defaults to the app's [ProfileAvatar]).
  final Widget? avatar;

  const ProfileDetailsHeader({
    super.key,
    required this.name,
    required this.bloodGroup,
    required this.onChat,
    required this.onCall,
    this.avatar,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSizes.pagePadding,
        AppSizes.profileDetailsAvatarTopGap,
        AppSizes.pagePadding,
        AppSizes.profileDetailsHeaderBottomGap,
      ),
      child: Column(
        children: [
          avatar ??
              const ProfileAvatar(
                size: AppSizes.profileDetailsAvatarSize,
              ),
          const SizedBox(height: AppSizes.profileDetailsAvatarNameGap),
          Text(
            name,
            textAlign: TextAlign.center,
            style: AppTextStyles.sectionTitle,
          ),
          const SizedBox(height: AppSizes.profileDetailsNameBloodGap),
          Directionality(
            textDirection: TextDirection.ltr,
            child: Text(
              bloodGroup,
              textAlign: TextAlign.center,
              style: AppTextStyles.body,
            ),
          ),
          const SizedBox(height: AppSizes.profileDetailsBloodButtonsGap),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: AppSizes.profileDetailsActionGap,
            runSpacing: 12,
            children: [
              ProfileDetailsActionButton(
                label: t(context, 'Chat Now'),
                onPressed: onChat,
                filled: true,
              ),
              ProfileDetailsActionButton(
                label: t(context, 'Call'),
                onPressed: onCall ?? () {},
                enabled: onCall != null,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Compact 113 x 44 action button used in the profile header.
class ProfileDetailsActionButton extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;
  final bool filled;
  final bool enabled;

  const ProfileDetailsActionButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.filled = false,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppSizes.profileDetailsActionRadius);
    final foreground = filled ? Colors.white : AppColors.accent;

    return Material(
      color: filled ? AppColors.primary : Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: filled
            ? BorderSide.none
            : const BorderSide(color: AppColors.accent),
      ),
      child: InkWell(
        onTap: enabled ? onPressed : null,
        child: SizedBox(
          width: AppSizes.profileDetailsActionWidth,
          height: AppSizes.profileDetailsActionHeight,
          child: Center(
            child: Text(
              label,
              style: AppTextStyles.profileAction.copyWith(color: foreground),
            ),
          ),
        ),
      ),
    );
  }
}

/// Two-state tab header for the profile details screen.
class ProfileDetailsTabBar extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onChanged;
  final List<String> labels;

  const ProfileDetailsTabBar({
    super.key,
    required this.selectedIndex,
    required this.onChanged,
    this.labels = const ['About', 'Create Ads'],
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: AppSizes.profileDetailsTabHeight,
          child: Row(
            children: [
              for (var index = 0; index < labels.length; index++)
                Expanded(
                  child: InkWell(
                    onTap: () => onChanged(index),
                    child: Center(
                      child: Text(
                        t(context, labels[index]),
                        textAlign: TextAlign.center,
                        style: AppTextStyles.profileTab,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        Row(
          children: [
            for (var index = 0; index < labels.length; index++)
              Expanded(
                child: Container(
                  height: 1,
                  color: index == selectedIndex
                      ? AppColors.accent
                      : AppColors.divider,
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// One label/value row of the profile details card.
class ProfileDetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  /// Optional tap handler (e.g. phone row opens the dialer).
  final VoidCallback? onTap;

  const ProfileDetailRow({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: AppSizes.profileDetailsRowHeight,
      child: InkWell(
        onTap: onTap,
        child: Padding(
        padding: const EdgeInsets.only(
          left: AppSizes.profileDetailsRowLeftPadding,
          right: AppSizes.profileDetailsRowRightPadding,
        ),
        child: Row(
          children: [
            Container(
              width: AppSizes.profileDetailsIconSize,
              height: AppSizes.profileDetailsIconSize,
              decoration: const BoxDecoration(
                color: AppColors.primaryDisabled,
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: AppSizes.profileDetailsIconGlyphSize,
                color: AppColors.accent,
              ),
            ),
            const SizedBox(width: AppSizes.profileDetailsIconLabelGap),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.body,
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                value,
                textAlign: TextAlign.end,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.body,
              ),
            ),
          ],
        ),
        ),
      ),
    );
  }
}

/// Square brand-colored social button under the About section.
class ProfileSocialButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback onPressed;

  /// Screen-reader label for the icon-only button.
  final String? semanticLabel;

  const ProfileSocialButton({
    super.key,
    required this.icon,
    required this.color,
    required this.onPressed,
    this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppSizes.profileDetailsSocialRadius);

    return Semantics(
      button: true,
      label: semanticLabel,
      child: Material(
        color: Colors.white,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: color),
        ),
        child: InkWell(
          onTap: onPressed,
          child: SizedBox(
            width: AppSizes.profileDetailsSocialSize,
            height: AppSizes.profileDetailsSocialSize,
            child: Icon(icon, size: 20, color: color),
          ),
        ),
      ),
    );
  }
}

/// Compact blood-request card shown on the Create Ads tab.
class ProfileAdCard extends StatelessWidget {
  final String bloodType;
  final String title;
  final String hospital;
  final String date;

  const ProfileAdCard({
    super.key,
    required this.bloodType,
    required this.title,
    required this.hospital,
    required this.date,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSizes.profileDetailsAdCardPadding,
        vertical: AppSizes.profileDetailsAdCardVerticalPadding,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppSizes.profileDetailsCardRadius),
        boxShadow: const [
          BoxShadow(
            color: AppColors.cardShadow,
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: AppSizes.profileDetailsAdBadgeSize,
            height: AppSizes.profileDetailsAdBadgeSize,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.primaryWash,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.primaryDisabled),
            ),
            child: Text(
              bloodType,
              style: AppTextStyles.profileTab.copyWith(color: AppColors.accent),
            ),
          ),
          const SizedBox(width: AppSizes.profileDetailsAdBadgeTextGap),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.profileTab,
                ),
                const SizedBox(height: AppSizes.profileDetailsAdTitleMetaGap),
                _AdMeta(icon: Icons.local_hospital_outlined, text: hospital),
                const SizedBox(height: AppSizes.profileDetailsAdMetaGap),
                _AdMeta(icon: Icons.schedule, text: date),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AdMeta extends StatelessWidget {
  final IconData icon;
  final String text;

  const _AdMeta({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(
          icon,
          size: AppSizes.profileDetailsAdMetaIconSize,
          color: AppColors.iconMuted,
        ),
        const SizedBox(width: AppSizes.profileDetailsAdMetaIconGap),
        Flexible(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.profileMeta,
          ),
        ),
      ],
    );
  }
}
