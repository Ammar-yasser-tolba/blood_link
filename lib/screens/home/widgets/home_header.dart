import 'package:flutter/material.dart';

import '../../../core/constants/app_spacing.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../models/user_model.dart';
import '../../../widgets/app_search_field.dart';
import '../../../widgets/user_avatar.dart';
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
    this.notificationBadgeCount = 0,
    this.onDonateChanged,
  });

  final UserModel user;
  final ValueChanged<String>? onSearchChanged;
  final ValueChanged<String>? onSearchSubmitted;
  final VoidCallback? onMessagesPressed;
  final VoidCallback? onNotificationsPressed;
  final VoidCallback? onProfilePressed;

  /// Unread notification count shown as a badge on the bell icon.
  final int notificationBadgeCount;

  /// Called when the Donate Blood switch toggles — drives the real donor
  /// availability state.
  final ValueChanged<bool>? onDonateChanged;

  @override
  Widget build(BuildContext context) {
    final double topInset = MediaQuery.paddingOf(context).top;

    // Adaptive height: the Stack sizes to the Column below, so the header
    // grows instead of overflowing when text scales up (Arabic, large
    // system font). Offsets below reproduce the original 147px layout at
    // scale 1.0: 20 top pad + 48 avatar row + 31 gap + 48 search.
    return Stack(
      clipBehavior: Clip.none,
      children: <Widget>[
        Positioned.fill(
          child: ClipRect(
            child: ColoredBox(
              color: AppColors.headerBackground,
              child: Stack(
                children: <Widget>[
                  PositionedDirectional(
                    top: -146,
                    end: -141,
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
        Padding(
          padding: EdgeInsetsDirectional.only(
            top: topInset + AppSpacing.headerProfileTop,
            start: AppSpacing.screenPadding,
            end: AppSpacing.screenPadding,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: <Widget>[
                  Semantics(
                    button: true,
                    label: 'Edit profile',
                    child: GestureDetector(
                      key: const Key('home_profile_avatar'),
                      behavior: HitTestBehavior.opaque,
                      onTap: onProfilePressed,
                      child: UserAvatar(
                        size: AppSpacing.headerAvatarSize,
                        avatarUrl: user.avatarUrl,
                        avatarPath: user.avatarPath,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.headerAvatarGap),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          user.name.isEmpty
                              ? t(context, 'User name')
                              : user.name,
                          style: AppTextStyles.userName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 7),
                        // Donate Blood is a REAL switch: its state is the
                        // user's donor availability. FittedBox shrinks the
                        // label instead of letting it push the row wider.
                        Row(
                          children: <Widget>[
                            Flexible(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: AlignmentDirectional.centerStart,
                                child: Text(
                                  '${t(context, 'Donate Blood')} :',
                                  style: AppTextStyles.userSubtitle,
                                  maxLines: 1,
                                ),
                              ),
                            ),
                            Transform.scale(
                              scale: 0.7,
                              child: Switch(
                                value: user.donateBloodEnabled ?? false,
                                onChanged: onDonateChanged,
                                activeThumbColor: Colors.white,
                                activeTrackColor: AppColors.primary,
                                inactiveThumbColor: Colors.white,
                                inactiveTrackColor:
                                    AppColors.primaryDisabled,
                              ),
                            ),
                          ],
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
                    badgeCount: notificationBadgeCount,
                    onPressed: onNotificationsPressed,
                  ),
                ],
              ),
              const SizedBox(height: 31),
              AppSearchField(
                onChanged: onSearchChanged,
                onSubmitted: onSearchSubmitted,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _HeaderIconButton extends StatelessWidget {
  const _HeaderIconButton({
    required this.icon,
    required this.label,
    this.badgeCount = 0,
    this.onPressed,
  });

  final IconData icon;
  final String label;
  final int badgeCount;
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
          child: Stack(
            clipBehavior: Clip.none,
            children: <Widget>[
              Icon(icon, size: 24, color: AppColors.textPrimary),
              if (badgeCount > 0)
                PositionedDirectional(
                  top: -4,
                  end: -6,
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    constraints:
                        const BoxConstraints(minWidth: 14, minHeight: 14),
                    decoration: const BoxDecoration(
                      color: Color(0xFFFF4747),
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      badgeCount > 9 ? '9+' : '$badgeCount',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 8,
                        fontWeight: FontWeight.w700,
                        height: 1,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
