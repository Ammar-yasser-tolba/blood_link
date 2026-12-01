import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants/profile_options.dart';
import '../../../../core/theme/bl_colors.dart';
import '../../../../core/utils/maps_launcher.dart';
import '../../../../l10n/app_strings.dart';
import '../../data/models/directory_listing_model.dart';
import '../../../../core/navigation/app_navigator.dart';
import '../../../../features/auth/presentation/providers/user_provider.dart';
import '../../../../features/notifications/data/services/app_prefs.dart';
import '../../data/services/directory_service.dart';
import '../../../../core/widgets/bl/bl_field.dart';
import '../../../../core/widgets/bl/bl_top_bar.dart';
import '../widgets/directory_listing_card.dart';
import '../../../../features/community/presentation/widgets/empty_state_view.dart';
import '../../../../features/chat/presentation/screens/chat_screen.dart';

class BloodDonateOrganizationScreen extends StatefulWidget {
  const BloodDonateOrganizationScreen({super.key});

  @override
  State<BloodDonateOrganizationScreen> createState() => _BloodDonateOrganizationScreenState();
}

class _BloodDonateOrganizationScreenState extends State<BloodDonateOrganizationScreen> {
  late String _city;

  @override
  void initState() {
    super.initState();
    // Profile governorate first (Firestore-synced), AppPrefs fallback —
    // same precedence as the donor/request lists.
    final String profile =
        context.read<UserProvider>().user.city?.trim() ?? '';
    final String pref = AppPrefs.city ?? '';
    _city = profile.isNotEmpty && profileGovernorates.contains(profile)
        ? profile
        : (pref.isNotEmpty && profileGovernorates.contains(pref)
            ? pref
            : 'Cairo');
  }

  List<DirectoryListingModel> get _organizations => DirectoryService
      .organizationsFor(_city.isEmpty ? null : _city);

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final List<DirectoryListingModel> organizations = _organizations;
    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(
        child: Column(
          children: [
            BlTopBar(title: t(context, 'Blood Donation Organization')),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                children: [
                  // Egypt only: a single governorate picker fed by the
                  // shared catalogue. Local filter state — it does not
                  // rewrite the user's profile governorate.
                  BlDropdownField<String>(
                    label: t(context, 'Governorate'),
                    hint: t(context, 'Select governorate'),
                    items: profileGovernorates,
                    value:
                        profileGovernorates.contains(_city) ? _city : null,
                    onChanged: (String? value) {
                      if (value != null) setState(() => _city = value);
                    },
                  ),
                  const SizedBox(height: 20),
                  if (organizations.isEmpty)
                    EmptyStateView(
                      message: t(context, 'Nothing found'),
                    )
                  else
                    for (int i = 0; i < organizations.length; i++) ...[
                      // Flow: Chat Now -> Chat (36). Organizations have no
                      // user account, so the conversation uses a stable
                      // org id derived from governorate + name — the same
                      // entry keeps the same conversation across filters.
                      DirectoryListingCard(
                        item: organizations[i],
                        onActionTap: () => AppNavigator.push(
                          context,
                          ChatScreen(
                            otherUserId:
                                'org_${organizations[i].governorate}_${organizations[i].title}',
                            otherName: organizations[i].title,
                          ),
                        ),
                        onMapTap: () => launchDirectoryMaps(
                            context, organizations[i]),
                      ),
                      if (i < organizations.length - 1)
                        const SizedBox(height: 14),
                    ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
