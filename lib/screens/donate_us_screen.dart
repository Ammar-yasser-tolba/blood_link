import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/theme/bl_colors.dart';
import '../core/utils/phone_launcher.dart';
import '../navigation/app_navigator.dart';
import '../core/donor_model.dart';
import '../services/blood_data_provider.dart';
import '../services/blood_data_service.dart';
import 'package:provider/provider.dart';
import 'donate_us/widgets/donation_info_card.dart';
import 'donate_us/widgets/donor_card.dart';
import 'profile_details.dart';
import '../widgets/bl/bl_top_bar.dart';
import '../l10n/app_strings.dart';

/// Donate Us screen.
class DonateUsScreen extends StatelessWidget {
  const DonateUsScreen({super.key, this.onBack});

  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final bool dark = Theme.of(context).brightness == Brightness.dark;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
        statusBarBrightness: dark ? Brightness.dark : Brightness.light,
        systemNavigationBarColor: c.background,
        systemNavigationBarIconBrightness: dark ? Brightness.light : Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: c.background,
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsetsDirectional.only(bottom: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Padding(
                  padding: const EdgeInsetsDirectional.symmetric(horizontal: 20),
                  child: BlTopBar(
                    title: t(context, 'Donate Us'),
                    // Default: the back arrow pops the screen.
                    onBack: onBack ?? () => Navigator.of(context).maybePop(),
                  ),
                ),
                const SizedBox(height: 24),
                Padding(
                  padding: const EdgeInsetsDirectional.symmetric(horizontal: 20),
                  child: DonationInfoCard(
                    onEmailTap: () => launchUrl(
                      Uri(scheme: 'mailto', path: 'info@bloodlink.app'),
                    ),
                    onPhoneTap: () =>
                        launchPhoneDialer(context, '+2010012345678'),
                  ),
                ),
                const SizedBox(height: 24),
                Padding(
                  padding: const EdgeInsetsDirectional.symmetric(horizontal: 20),
                  child: Text(
                    t(context, 'See who helped us'),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: c.ink,
                          fontWeight: FontWeight.w700,
                        ),
                    textAlign: TextAlign.start,
                  ),
                ),
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsetsDirectional.symmetric(horizontal: 20),
                  child: const _DonorList(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DonorList extends StatelessWidget {
  const _DonorList();

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    final List<DonorModel> donors =
        context.watch<BloodDataProvider>().donors;

    return Column(
      children: <Widget>[
        for (int index = 0; index < donors.length; index++) ...<Widget>[
          if (index > 0) const SizedBox(height: 8),
          DonorCard(
            name: donors[index].name,
            phone: donors[index].phoneNumber,
            // Flow: a supporter card opens THAT donor's User Profile.
            onTap: () => AppNavigator.push(
              context,
              ProfileDetailsScreen(
                subject: BloodDataService.donorSubject(donors[index]),
              ),
            ),
          ),
        ],
        if (donors.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 24),
            child: Center(
              child: Text(
                t(context, 'Sorry nothing found'),
                style: tt.bodyMedium?.copyWith(color: c.inkMuted),
              ),
            ),
          ),
      ],
    );
  }
}
