import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/utils/phone_launcher.dart';

import '../../../../core/constants/profile_options.dart';
import '../../../../core/theme/bl_colors.dart';
import '../../../../core/utils/maps_launcher.dart';
import '../../../../l10n/app_strings.dart';
import '../../data/models/directory_listing_model.dart';
import '../../../../features/auth/presentation/providers/user_provider.dart';
import '../../../../features/notifications/data/services/app_prefs.dart';
import '../../data/services/directory_service.dart';
import '../../../../core/widgets/bl/bl_field.dart';
import '../../../../core/widgets/bl/bl_top_bar.dart';
import '../widgets/directory_listing_card.dart';
import '../../../../features/community/presentation/widgets/empty_state_view.dart';

class AmbulanceScreen extends StatefulWidget {
  const AmbulanceScreen({super.key});

  @override
  State<AmbulanceScreen> createState() => _AmbulanceScreenState();
}

class _AmbulanceScreenState extends State<AmbulanceScreen> {
  late String _city;

  @override
  void initState() {
    super.initState();
    // Scope = the profile governorate (Firestore-synced across devices);
    // AppPrefs is only a fallback. Same precedence as the donor/request
    // lists — a stale pref used to open these screens on the wrong city.
    final String profile =
        context.read<UserProvider>().user.city?.trim() ?? '';
    final String pref = AppPrefs.city ?? '';
    _city = profile.isNotEmpty && profileGovernorates.contains(profile)
        ? profile
        : (pref.isNotEmpty && profileGovernorates.contains(pref)
            ? pref
            : 'Cairo');
  }

  List<DirectoryListingModel> get _ambulances => DirectoryService
      .ambulancesFor(_city.isEmpty ? null : _city);

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final List<DirectoryListingModel> ambulances = _ambulances;
    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(
        child: Column(
          children: [
            BlTopBar(title: t(context, 'Ambulance')),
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
                  if (ambulances.isEmpty)
                    EmptyStateView(
                      message: t(context, 'Nothing found'),
                    )
                  else
                    for (int i = 0; i < ambulances.length; i++) ...[
                      // Call Now opens the phone dialer via url_launcher.
                      DirectoryListingCard(
                        item: ambulances[i],
                        onActionTap: ambulances[i].phone == null
                            ? null
                            : () => launchPhoneDialer(
                                  context, ambulances[i].phone!,
                                ),
                        onMapTap: () =>
                            launchDirectoryMaps(context, ambulances[i]),
                      ),
                      if (i < ambulances.length - 1)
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
