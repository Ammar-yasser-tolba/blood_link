import 'package:flutter/material.dart';

import '../../../core/constants/app_spacing.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../models/user_model.dart';
import '../../../widgets/app_search_field.dart';
import '../../../l10n/app_strings.dart';

class HomeHeader extends StatelessWidget {
  const HomeHeader({
    super.key,
    required this.user,
    this.onSearchChanged,
    this.onSearchSubmitted,
    this.onMessagesPressed,
    this.onNotificationsPressed,
    this.onProfilePressed,
  });

  final UserModel user;
  final ValueChanged<String>? onSearchChanged;
  final ValueChanged<String>? onSearchSubmitted;
  final VoidCallback? onMessagesPressed;
  final VoidCallback? onNotificationsPressed;
  final VoidCallback? onProfilePressed;

  @override
  Widget build(BuildContext context) {
    final double topInset = MediaQuery.paddingOf(context).top;

    return SizedBox(
      height: topInset + 147,
      child: Stack(
        clipBehavior: Clip.none,
        children: <Widget>[
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: topInset + AppSpacing.headerHeightBelowStatusBar,
            child: ClipRect(
              child: ColoredBox(
                color: AppColors.headerBackground,
                child: Stack(
                  children: <Widget>[
                    Positioned(
                      top: -146,
                      right: -141,
                      child: Container(
                        width: 272,
                        height: 272,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppColors.headerRing,
                            width: 31,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            top: topInset + AppSpacing.headerProfileTop,
            left: AppSpacing.screenPadding,
            right: AppSpacing.screenPadding,
            child: SizedBox(
              height: AppSpacing.headerAvatarSize,
              child: Row(
                children: <Widget>[
                  Semantics(
                    button: true,
                    label: 'Edit profile',
                    child: GestureDetector(
                      key: const Key('home_profile_avatar'),
                      behavior: HitTestBehavior.opaque,
                      onTap: onProfilePressed,
                      child: _UserAvatar(assetPath: user.avatarAsset),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.headerAvatarGap),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          user.name.isEmpty ? t(context, 'User name') : user.name,
                          style: AppTextStyles.userName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 7),
                        Text.rich(
                          TextSpan(
                            children: <InlineSpan>[
                              TextSpan(text: '${t(context, 'Donate Blood')} : '),
                              TextSpan(
                                text: (user.donateBloodEnabled ?? false)
                                    ? t(context, 'On')
                                    : t(context, 'Off'),
                                style: AppTextStyles.userSubtitle.copyWith(
                                  color: AppColors.primary,
                                ),
                              ),
                            ],
                          ),
                          style: AppTextStyles.userSubtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  _HeaderIconButton(
                    icon: Icons.mail_outline_rounded,
                    label: 'Messages',
                    onPressed: onMessagesPressed,
                  ),
                  const SizedBox(width: 16),
                  _HeaderIconButton(
                    icon: Icons.notifications_none_rounded,
                    label: 'Notifications',
                    onPressed: onNotificationsPressed,
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            top: topInset + AppSpacing.headerSearchTop,
            left: AppSpacing.screenPadding,
            right: AppSpacing.screenPadding,
            child: AppSearchField(
              onChanged: onSearchChanged,
              onSubmitted: onSearchSubmitted,
            ),
          ),
        ],
      ),
    );
  }
}

class _UserAvatar extends StatelessWidget {
  const _UserAvatar({required this.assetPath});

  final String assetPath;

  @override
  Widget build(BuildContext context) {
    return ClipOval(
      child: Image.asset(
        assetPath,
        width: AppSpacing.headerAvatarSize,
        height: AppSpacing.headerAvatarSize,
        fit: BoxFit.cover,
        errorBuilder: (BuildContext context, Object error, StackTrace? stack) {
          return Container(
            width: AppSpacing.headerAvatarSize,
            height: AppSpacing.headerAvatarSize,
            color: AppColors.contributionRedSurface,
            child: const Icon(
              Icons.person_rounded,
              color: AppColors.primary,
              size: 26,
            ),
          );
        },
      ),
    );
  }
}

class _HeaderIconButton extends StatelessWidget {
  const _HeaderIconButton({
    required this.icon,
    required this.label,
    this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onPressed,
        child: SizedBox(
          width: 24,
          height: 24,
          child: Icon(icon, size: 24, color: AppColors.textPrimary),
        ),
      ),
    );
  }
}
