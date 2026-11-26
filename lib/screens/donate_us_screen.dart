import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../core/app_colors.dart';
import '../core/constants/app_spacing.dart';
import '../core/theme/app_text_styles.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/utils/phone_launcher.dart';

import '../navigation/app_navigator.dart';
import '../core/donor_model.dart';
import '../services/blood_data_provider.dart';
import '../services/blood_data_service.dart';
import 'package:provider/provider.dart';
import 'donate_us/widgets/donation_info_card.dart';
import 'donate_us/widgets/donor_card.dart';
import 'profile_details.dart';
import '../l10n/app_strings.dart';

/// Donate Us screen: UI only.
///
/// All tappable elements keep empty callbacks in this phase; navigation and
/// backend wiring are handled in later phases.
class DonateUsScreen extends StatelessWidget {
  const DonateUsScreen({super.key, this.onBack});

  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
        systemNavigationBarColor: AppColors.background,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsetsDirectional.only(bottom: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Padding(
                  padding: const EdgeInsetsDirectional.symmetric(horizontal: 20),
                  child: _TopBar(
                    // Default: the back arrow pops the screen.
                    onBack: onBack ?? () => Navigator.of(context).maybePop(),
                  ),
                ),
                const SizedBox(height: 48),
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
                const SizedBox(height: AppSpacing.donateSectionTopGap),
                Padding(
                  padding: const EdgeInsetsDirectional.symmetric(horizontal: 20),
                  child: Text(
                    t(context, 'See who helped us'),
                    style: AppTextStyles.donateSectionTitle,
                    textAlign: TextAlign.start,
                  ),
                ),
                const SizedBox(height: 14),
                Padding(
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: AppSpacing.donateDonorHorizontal,
                  ),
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

class _TopBar extends StatelessWidget {
  const _TopBar({required this.onBack});

  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: Stack(
        alignment: AlignmentDirectional.center,
        children: <Widget>[
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Semantics(
              button: true,
              label: t(context, 'Back'),
              child: InkWell(
                onTap: onBack ?? () {},
                borderRadius: BorderRadius.circular(24),
                child: Padding(
                  padding: const EdgeInsetsDirectional.all(12),
                  child: Transform.scale(
                    scaleX: Directionality.of(context) == TextDirection.rtl
                        ? -1
                        : 1,
                    alignment: Alignment.center,
                    child: SvgPicture.asset(
                      'assets/images/Icons/ArrowBack.svg',
                      width: 24,
                      height: 24,
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
              ),
            ),
          ),
          Text(t(context, 'Donate Us'), style: AppTextStyles.donateTitle),
        ],
      ),
    );
  }
}

class _DonorList extends StatelessWidget {
  const _DonorList();

  @override
  Widget build(BuildContext context) {
    final List<DonorModel> donors =
        context.watch<BloodDataProvider>().donors;

    return Column(
      children: <Widget>[
        for (int index = 0; index < donors.length; index++) ...<Widget>[
          if (index > 0)
            const SizedBox(height: AppSpacing.donateDonorCardGap),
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
            child: Center(child: Text(t(context, 'Sorry nothing found'))),
          ),
      ],
    );
  }
}
