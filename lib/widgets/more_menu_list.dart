import 'package:flutter/material.dart';
import '../core/app_colors.dart';
import '../models/more_menu_item_model.dart';
import '../screens/ambulance_screen.dart';
import '../screens/blood_donate_organization_screen.dart';
import '../screens/create_donor_blood_screen.dart';
import '../screens/create_request_screen.dart';
import '../screens/search_results_hashtag_screen.dart';

class MoreMenuList extends StatelessWidget {
  final List<MoreMenuItemModel>? items;

  const MoreMenuList({super.key, this.items});

  static const Color _iconCircleBg = Color(0xFFFCE8E8);
  static const Color _dividerColor = Color(0xFFF4F4F7);
  static const Color _chevronColor = Color(0xFF6E6B6B);

  static const List<MoreMenuItemModel> defaultItems = [
    MoreMenuItemModel(icon: Icons.water_drop, title: 'Create Request Blood'),
    MoreMenuItemModel(icon: Icons.add_box_rounded, title: 'Create Donot Blood'),
    MoreMenuItemModel(icon: Icons.local_hospital, title: 'Blood Donat Organization'),
    MoreMenuItemModel(icon: Icons.local_shipping, title: 'Ambulance'),
    MoreMenuItemModel(icon: Icons.email, title: 'Inbox'),
    MoreMenuItemModel(icon: Icons.person, title: 'Work as volunteer'),
    MoreMenuItemModel(icon: Icons.sell, title: 'Tags'),
    MoreMenuItemModel(icon: Icons.list_alt, title: 'FAQ'),
    MoreMenuItemModel(icon: Icons.assignment, title: 'Blog'),
    MoreMenuItemModel(icon: Icons.settings, title: 'Settings'),
    MoreMenuItemModel(icon: Icons.swap_calls, title: 'Compatibility'),
    MoreMenuItemModel(icon: Icons.volunteer_activism, title: 'Donate Us'),
  ];

  @override
  Widget build(BuildContext context) {
    final menuItems = items ?? defaultItems;

    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 20),
      itemCount: menuItems.length,
      separatorBuilder: (_, _) => const Divider(
        height: 1,
        thickness: 1,
        color: _dividerColor,
      ),
      itemBuilder: (context, index) {
        final item = menuItems[index];
        return InkWell(
          onTap: item.onTap ?? () => _handleDefaultTap(context, item.title),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: const BoxDecoration(
                    color: _iconCircleBg,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    item.icon,
                    size: 18,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    item.title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w400,
                      color: AppColors.text,
                    ),
                  ),
                ),
                const Icon(
                  Icons.chevron_right,
                  size: 20,
                  color: _chevronColor,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _handleDefaultTap(BuildContext context, String title) {
    Widget? destination;
    switch (title) {
      case 'Create Request Blood':
        destination = const CreateRequestScreen();
        break;
      case 'Create Donot Blood':
        destination = const CreateDonorBloodScreen();
        break;
      case 'Blood Donat Organization':
        destination = const BloodDonateOrganizationScreen();
        break;
      case 'Ambulance':
        destination = const AmbulanceScreen();
        break;
      case 'Tags':
        destination = const SearchResultsHashtagScreen();
        break;
    }
    if (destination != null) {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => destination!),
      );
    }
  }
}
