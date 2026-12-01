import 'package:flutter/material.dart';

import '../../../../core/theme/bl_colors.dart';
import '../../../../l10n/app_strings.dart';
import '../../../../core/models/more_menu_item_model.dart';
import '../../../../core/navigation/app_navigator.dart';
import '../../../donors/presentation/screens/ambulance_screen.dart';
import '../screens/announcements_screen.dart';
import '../screens/blog_screen.dart';
import '../../../donors/presentation/screens/blood_banks_screen.dart';
import '../../../donors/presentation/screens/blood_donate_organization_screen.dart';
import '../screens/campaigns_screen.dart';
import '../../../donors/presentation/screens/compatibility_screen.dart';
import '../../../donors/presentation/screens/create_donor_blood_screen.dart';
import '../../../requests/presentation/screens/create_request.dart';
import '../screens/donate_us_screen.dart';
import '../../../account/presentation/screens/donor_qr_card_screen.dart';
import '../screens/faq_screen.dart';
import '../screens/health_tips_screen.dart';
import '../../../requests/presentation/screens/governorate_demand_screen.dart';
import '../../../chat/presentation/screens/inbox_screen.dart';
import '../../../requests/presentation/screens/leaderboard_screen.dart';
import '../../../requests/presentation/screens/my_donations_screen.dart';
import '../../../requests/presentation/screens/my_pledges_screen.dart';
import '../../../account/presentation/screens/settings_screen.dart';
import '../screens/tags_screen.dart';
import '../../../requests/presentation/screens/thankyou_wall_screen.dart';
import '../../../requests/presentation/screens/watchlist_screen.dart';
import '../screens/work_as_volunteer_screen.dart';

/// More-tab menu list (design 29.1/29.2): pastel icon circles + label +
/// chevron rows separated by hairlines.
class MoreMenuList extends StatelessWidget {
  final List<MoreMenuItemModel>? items;

  const MoreMenuList({super.key, this.items});

  static const List<MoreMenuItemModel> defaultItems = [
    MoreMenuItemModel(icon: Icons.water_drop_outlined, title: 'Create Request Blood'),
    MoreMenuItemModel(icon: Icons.add_box_outlined, title: 'Create Donor Blood'),
    MoreMenuItemModel(icon: Icons.local_hospital_outlined, title: 'Blood Donation Organization'),
    MoreMenuItemModel(icon: Icons.bloodtype_outlined, title: 'Blood Banks'),
    MoreMenuItemModel(icon: Icons.local_shipping_outlined, title: 'Ambulance'),
    MoreMenuItemModel(icon: Icons.mail_outline, title: 'Inbox'),
    MoreMenuItemModel(icon: Icons.person_outline, title: 'Work as Volunteer'),
    MoreMenuItemModel(icon: Icons.volunteer_activism, title: 'My donations'),
    MoreMenuItemModel(icon: Icons.sell_outlined, title: 'Tags'),
    MoreMenuItemModel(icon: Icons.help_outline, title: 'FAQ'),
    MoreMenuItemModel(icon: Icons.article_outlined, title: 'Blog'),
    MoreMenuItemModel(icon: Icons.campaign_outlined, title: 'Announcements'),
    MoreMenuItemModel(icon: Icons.lightbulb_outline, title: 'Health Tips'),
    MoreMenuItemModel(icon: Icons.settings_outlined, title: 'Settings'),
    MoreMenuItemModel(icon: Icons.compare_arrows, title: 'Compatibility'),
    MoreMenuItemModel(icon: Icons.volunteer_activism_outlined, title: 'Donate Us'),
    MoreMenuItemModel(icon: Icons.campaign_outlined, title: 'Campaigns'),
    MoreMenuItemModel(icon: Icons.emoji_events_outlined, title: 'Leaderboard'),
    MoreMenuItemModel(icon: Icons.favorite_outline, title: 'Thank-you Wall'),
    MoreMenuItemModel(icon: Icons.bookmark_outline, title: 'Saved searches'),
    MoreMenuItemModel(icon: Icons.volunteer_activism, title: 'My pledges'),
    MoreMenuItemModel(icon: Icons.insights_outlined, title: 'Where blood is needed'),
    MoreMenuItemModel(icon: Icons.qr_code_2_outlined, title: 'My donor card'),
  ];

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final menuItems = items ?? defaultItems;

    return Column(
      children: <Widget>[
        for (int i = 0; i < menuItems.length; i++) ...<Widget>[
          _MenuRow(
            item: menuItems[i],
            colorIndex: i,
            onTap: menuItems[i].onTap ??
                () => _handleDefaultTap(context, menuItems[i].title),
          ),
          if (i < menuItems.length - 1)
            Divider(height: 1, thickness: 1, color: c.divider),
        ],
      ],
    );
  }

  /// Pastel icon-circle palette drawn from theme tokens so both light and
  /// dark themes stay readable.
  static List<(Color, Color)> _palette(BlColors c) => <(Color, Color)>[
        (c.badgeInfoBg, c.badgeInfoFg),
        (c.badgeOpenBg, c.badgeOpenFg),
        (c.badgeUrgentBg, c.badgeUrgentFg),
        (c.badgeVerifiedBg, c.badgeVerifiedFg),
        (c.blush, c.crimson),
        (c.primarySoft, c.primarySoftFg),
      ];

  /// Every menu row leads to its flow screen (29 More -> 23/31/32/33/22/37/38/40/41/42/43/45).
  void _handleDefaultTap(BuildContext context, String title) {
    final Widget? destination = switch (title) {
      'Create Request Blood' => const CreateRequestScreen(),
      'Create Donor Blood' => const CreateDonorBloodScreen(),
      'Blood Donation Organization' => const BloodDonateOrganizationScreen(),
      'Blood Banks' => const BloodBanksScreen(),
      'Ambulance' => const AmbulanceScreen(),
      'Inbox' => const InboxScreen(),
      'Work as Volunteer' => const WorkAsVolunteerScreen(),
      'My donations' => const MyDonationsScreen(),
      'Tags' => const TagsScreen(),
      'FAQ' => const FaqScreen(),
      'Blog' => const BlogScreen(),
      'Announcements' => const AnnouncementsScreen(),
      'Health Tips' => const HealthTipsScreen(),
      'Settings' => const SettingsScreen(),
      'Compatibility' => const CompatibilityScreen(),
      'Donate Us' => const DonateUsScreen(),
      'Campaigns' => const CampaignsScreen(),
      'Leaderboard' => const LeaderboardScreen(),
      'Thank-you Wall' => const ThankYouWallScreen(),
      'Saved searches' => const WatchlistScreen(),
      'My pledges' => const MyPledgesScreen(),
      'Where blood is needed' => const GovernorateDemandScreen(),
      'My donor card' => const DonorQrCardScreen(),
      _ => null,
    };
    if (destination != null) {
      AppNavigator.push(context, destination);
    }
  }
}

class _MenuRow extends StatelessWidget {
  const _MenuRow({
    required this.item,
    required this.colorIndex,
    required this.onTap,
  });

  final MoreMenuItemModel item;
  final int colorIndex;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    final (Color bg, Color fg) =
        MoreMenuList._palette(c)[colorIndex % 6];

    return Semantics(
      button: true,
      label: t(context, item.title),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 4),
          child: Row(
            children: <Widget>[
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: bg,
                  shape: BoxShape.circle,
                ),
                child: Icon(item.icon, size: 18, color: fg),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  // Titles stay English keys for routing; only the
                  // displayed text is translated.
                  t(context, item.title),
                  style: tt.bodyLarge?.copyWith(color: c.ink),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Directionality.of(context) == TextDirection.rtl
                    ? Icons.chevron_left_rounded
                    : Icons.chevron_right_rounded,
                size: 22,
                color: c.hint,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
