import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../core/app_colors.dart';
import '../core/constants/app_spacing.dart';
import '../core/theme/app_text_styles.dart';
import '../navigation/app_navigator.dart';
import 'donate_us/widgets/donation_info_card.dart';
import 'donate_us/widgets/donor_card.dart';
import 'profile_details.dart';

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
                const Padding(
                  padding: EdgeInsetsDirectional.symmetric(horizontal: 20),
                  child: DonationInfoCard(),
                ),
                const SizedBox(height: AppSpacing.donateSectionTopGap),
                Padding(
                  padding: const EdgeInsetsDirectional.symmetric(horizontal: 20),
                  child: Text(
                    'See who helped us',
                    style: AppTextStyles.donateSectionTitle,
                    textAlign: TextAlign.start,
                  ),
                ),
                const SizedBox(height: 14),
                Padding(
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: AppSpacing.donateDonorHorizontal,
                  ),
                  child: _DonorList(
                    // Flow: a supporter card opens the User Profile (17).
                    onTap: () => AppNavigator.push(
                      context,
                      const ProfileDetailsScreen(),
                    ),
                  ),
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
              label: 'Back',
              child: InkWell(
                onTap: onBack ?? () {},
                borderRadius: BorderRadius.circular(24),
                child: Padding(
                  padding: const EdgeInsetsDirectional.all(12),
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
          Text('Donate Us', style: AppTextStyles.donateTitle),
        ],
      ),
    );
  }
}

class _DonorList extends StatelessWidget {
  const _DonorList({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final List<(String, String)> donors = <(String, String)>[
      ('Ronald Richards', 'Call : +88123 456 79'),
      ('Theresa Webb', 'Call : +88123 456 79'),
      ('Kathryn Murphy', 'Call : +88123 456 79'),
      ('Marvin McKinney', 'Call : +88123 456 79'),
    ];

    return Column(
      children: <Widget>[
        for (int index = 0; index < donors.length; index++) ...<Widget>[
          if (index > 0)
            const SizedBox(height: AppSpacing.donateDonorCardGap),
          DonorCard(
            name: donors[index].$1,
            phone: donors[index].$2,
            onTap: onTap,
          ),
        ],
      ],
    );
  }
}
