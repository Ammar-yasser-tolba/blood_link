import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/bl_colors.dart';
import '../../../../core/theme/bl_theme.dart';
import '../../../../core/utils/phone_launcher.dart';
import '../../../requests/data/services/blood_data_provider.dart';
import 'donate_us/widgets/donation_info_card.dart';
import '../../../../core/widgets/bl/bl_top_bar.dart';
import '../../../../l10n/app_strings.dart';

/// Donate Us screen.
class DonateUsScreen extends StatelessWidget {
  const DonateUsScreen({super.key, this.onBack});

  final VoidCallback? onBack;

  static const String _email = 'info@bloodlink.app';

  Future<void> _openEmail(BuildContext context) async {
    final Uri uri = Uri(scheme: 'mailto', path: _email);
    try {
      if (!await launchUrl(uri)) {
        if (context.mounted) _showLinkError(context);
      }
    } catch (_) {
      if (context.mounted) _showLinkError(context);
    }
  }

  static void _showLinkError(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(t(context, 'Could not open the app.'))),
    );
  }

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
                    onEmailTap: () => _openEmail(context),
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
                  child: const _SupportersStats(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Aggregated supporter stats — REAL counts only, no user identities.
/// Privacy: this screen must never list registered users' names, phones
/// or profiles; totals come from the live data layer.
class _SupportersStats extends StatelessWidget {
  const _SupportersStats();

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    final BloodDataProvider data = context.watch<BloodDataProvider>();
    final int totalDonors = data.donors.length;
    // Units donated = pledged units on fulfilled requests (real completed
    // donations recorded through the pledge lifecycle).
    final int unitsDonated = data.requests
        .where((r) => r.status == 'fulfilled')
        .fold<int>(0, (int sum, r) => sum + r.pledgedUnits);

    Widget stat(String label, int value) => Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(
                horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(BlTheme.radiusCard),
              border: Border.all(color: c.fieldBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  '$value',
                  style: tt.headlineSmall?.copyWith(
                    color: c.ink,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  label,
                  style: tt.labelSmall?.copyWith(color: c.inkMuted),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        );

    return Row(
      children: <Widget>[
        stat(t(context, 'Total donors'), totalDonors),
        const SizedBox(width: 12),
        stat(t(context, 'Units donated'), unitsDonated),
      ],
    );
  }
}
