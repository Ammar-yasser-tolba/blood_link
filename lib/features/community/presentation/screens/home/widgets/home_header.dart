import 'package:flutter/material.dart';

import '../../../../../../core/theme/bl_colors.dart';
import '../../../../../../l10n/app_strings.dart';
import '../../../../../auth/presentation/models/user_model.dart';
import '../../../../../../core/widgets/bl/bl_field.dart';
import '../../../../../account/presentation/widgets/user_avatar.dart';

/// Home header (design 14.2): "Welcome to Blood Link" eyebrow, "Hi, {name}"
/// greeting, mail + bell icons (bell carries the real unread badge) and the
/// user's avatar (-> profile edit). The Donate Blood switch stays real —
/// it is the donor-availability toggle. Below: the live search bar.
class HomeHeader extends StatelessWidget {
  const HomeHeader({
    super.key,
    required this.user,
    this.onSearchSubmitted,
    this.onMessagesPressed,
    this.onNotificationsPressed,
    this.onProfilePressed,
    this.onFilterPressed,
    this.notificationBadgeCount = 0,
    this.messageBadgeCount = 0,
    this.onDonateChanged,
  });

  final UserModel user;
  final ValueChanged<String>? onSearchSubmitted;
  final VoidCallback? onMessagesPressed;
  final VoidCallback? onNotificationsPressed;
  final VoidCallback? onProfilePressed;

  /// Trailing filter button on the search bar.
  final VoidCallback? onFilterPressed;

  /// Unread notification count shown as a badge on the bell icon.
  final int notificationBadgeCount;

  /// Unread conversation count shown as a badge on the mail icon.
  final int messageBadgeCount;

  /// Called when the Donate Blood switch toggles — drives the real donor
  /// availability state.
  final ValueChanged<bool>? onDonateChanged;

  /// U1: morning before noon, afternoon until 18:00, evening after.
  static String _greetingKey() {
    final int h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 18) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    final double topInset = MediaQuery.paddingOf(context).top;

    return Padding(
      padding: EdgeInsetsDirectional.only(
        top: topInset + 8,
        start: 24,
        end: 24,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      t(context, 'Welcome to Blood Link').toUpperCase(),
                      style: tt.labelSmall?.copyWith(
                        color: c.crimson,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.1,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      // U1: time-of-day greeting.
                      '${t(context, _greetingKey())}, ${user.name.isEmpty ? t(context, 'User name') : user.name}',
                      style: tt.displaySmall?.copyWith(color: c.ink),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 8),
                    // Donate Blood switch — real donor availability state.
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Flexible(
                          child: Text(
                            t(context, 'Donate Blood'),
                            style: tt.bodySmall?.copyWith(color: c.inkMuted),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Transform.scale(
                          scale: 0.75,
                          child: Switch(
                            value: user.donateBloodEnabled ?? false,
                            onChanged: onDonateChanged,
                            activeThumbColor: c.onPrimary,
                            activeTrackColor: c.crimson,
                            inactiveThumbColor: c.onPrimary,
                            inactiveTrackColor: c.fieldBorder,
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
                label: t(context, 'Messages'),
                badgeCount: messageBadgeCount,
                onPressed: onMessagesPressed,
              ),
              const SizedBox(width: 10),
              _HeaderIconButton(
                icon: Icons.notifications_none_rounded,
                label: t(context, 'Notifications'),
                badgeCount: notificationBadgeCount,
                onPressed: onNotificationsPressed,
              ),
              const SizedBox(width: 10),
              Semantics(
                button: true,
                label: t(context, 'Edit profile'),
                child: GestureDetector(
                  key: const Key('home_profile_avatar'),
                  behavior: HitTestBehavior.opaque,
                  onTap: onProfilePressed,
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: c.surface,
                      shape: BoxShape.circle,
                      border: Border.all(color: c.fieldBorder),
                      boxShadow: <BoxShadow>[
                        BoxShadow(
                          color: c.shadow,
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: UserAvatar(
                      size: 44,
                      avatarUrl: user.avatarUrl,
                      avatarPath: user.avatarPath,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          BlSearchBar(
            hint: t(context, 'Search blood, donors, city...'),
            onSubmitted: onSearchSubmitted,
            trailing: IconButton(
              onPressed: onFilterPressed,
              icon: Icon(Icons.tune_rounded, size: 20, color: c.hint),
              tooltip: t(context, 'Search'),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            ),
          ),
        ],
      ),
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
    final BlColors c = context.bl;
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onPressed,
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: c.fieldBorder),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: c.shadow,
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Stack(
            clipBehavior: Clip.none,
            children: <Widget>[
              Center(child: Icon(icon, size: 22, color: c.ink)),
              if (badgeCount > 0)
                PositionedDirectional(
                  top: -4,
                  end: -6,
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    constraints:
                        const BoxConstraints(minWidth: 14, minHeight: 14),
                    decoration: BoxDecoration(
                      color: c.crimson,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      badgeCount > 9 ? '9+' : '$badgeCount',
                      style: TextStyle(
                        color: c.onPrimary,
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
