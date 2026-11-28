import 'package:flutter/material.dart';

import '../../../core/constants/app_spacing.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../l10n/app_strings.dart';

/// Shared page layout for the three profile setup steps.
class ProfileSetupPage extends StatelessWidget {
  const ProfileSetupPage({
    super.key,
    required this.subtitle,
    required this.content,
    required this.footer,
    this.showSkip = false,
    this.onBack,
    this.onSkip,
    this.pinFooter = false,
  });

  final String subtitle;
  final Widget content;
  final Widget footer;
  final bool showSkip;
  final VoidCallback? onBack;
  final VoidCallback? onSkip;
  final bool pinFooter;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: pinFooter ? _buildPinnedFooterLayout() : _buildScrollLayout(),
      ),
    );
  }

  Widget _buildHeader() {
    return _ProfileSetupHeader(
      subtitle: subtitle,
      showSkip: showSkip,
      onBack: onBack,
      onSkip: onSkip,
    );
  }

  Widget _buildScrollLayout() {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _buildHeader(),
          content,
          const SizedBox(height: AppSpacing.profileButtonTopGap),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.screenPadding,
            ),
            child: footer,
          ),
          const SizedBox(height: AppSpacing.profileBottomPadding),
        ],
      ),
    );
  }

  Widget _buildPinnedFooterLayout() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[_buildHeader(), content],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.screenPadding,
          ),
          child: footer,
        ),
        const SizedBox(height: AppSpacing.profileBottomPadding),
      ],
    );
  }
}

class _ProfileSetupHeader extends StatelessWidget {
  const _ProfileSetupHeader({
    required this.subtitle,
    required this.showSkip,
    this.onBack,
    this.onSkip,
  });

  final String subtitle;
  final bool showSkip;
  final VoidCallback? onBack;
  final VoidCallback? onSkip;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SizedBox(
          height: AppSpacing.profileTopBarHeight,
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: Padding(
              padding: const EdgeInsetsDirectional.only(
                start: AppSpacing.screenPadding,
              ),
              child: Semantics(
                button: true,
                label: 'Back',
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onBack,
                  child: const SizedBox(
                    width: 40,
                    height: AppSpacing.profileTopBarHeight,
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Icon(
                        Icons.arrow_back_ios_new_rounded,
                        size: 20,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        Container(height: 1, color: AppColors.profileDivider),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenPadding,
            AppSpacing.profileTitleTopGap,
            AppSpacing.screenPadding,
            AppSpacing.profileHeaderBottomGap,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(
                    child: Text(
                      'Profile Setup',
                      style: AppTextStyles.screenTitle,
                    ),
                  ),
                  if (showSkip)
                    Semantics(
                      button: true,
                      label: 'Skip',
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: onSkip,
                        child: Padding(
                          padding: const EdgeInsetsDirectional.only(start: 16),
                          child: Text(t(context, 'Skip'), style: AppTextStyles.skipLabel),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.profileTitleSubtitleGap),
              Text(t(context, subtitle), style: AppTextStyles.screenSubtitle),
            ],
          ),
        ),
        Container(height: 1, color: AppColors.profileDivider),
      ],
    );
  }
}
