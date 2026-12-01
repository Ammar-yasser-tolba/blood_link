import 'package:flutter/material.dart';

import '../../../../../../core/theme/bl_colors.dart';
import '../../../../../../l10n/app_strings.dart';

/// Shared page layout for the three profile setup steps (design screens
/// 09 / 11 / 13): small "Profile setup" header with back arrow, a step row
/// ("STEP n OF 3" + section tag), big title, subtitle, scrollable content
/// and a pinned footer with an optional caption under the button.
class ProfileSetupPage extends StatelessWidget {
  const ProfileSetupPage({
    super.key,
    required this.stepLabel,
    required this.tag,
    required this.title,
    required this.subtitle,
    required this.content,
    required this.footer,
    this.showSkip = false,
    this.onBack,
    this.onSkip,
    this.footerCaption,
  });

  /// e.g. 'STEP 1 OF 3'
  final String stepLabel;

  /// e.g. 'PERSONAL' / 'BASIC' / 'PHOTO' — small caps tag on the step row.
  final String tag;
  final String title;
  final String subtitle;
  final Widget content;
  final Widget footer;
  final bool showSkip;
  final VoidCallback? onBack;
  final VoidCallback? onSkip;

  /// Small helper text under the footer button (e.g. "Step 1 takes about
  /// 30 seconds").
  final String? footerCaption;

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            // ----- Top bar: back arrow + "Profile setup" -----
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: Row(
                children: <Widget>[
                  IconButton(
                    onPressed: onBack ?? () => Navigator.of(context).maybePop(),
                    icon: Transform.scale(
                      scaleX: Directionality.of(context) == TextDirection.rtl
                          ? -1
                          : 1,
                      child: Icon(
                        Icons.arrow_back_ios_new_rounded,
                        size: 20,
                        color: c.ink,
                      ),
                    ),
                    tooltip: t(context, 'back'),
                  ),
                  Expanded(
                    child: Text(
                      t(context, 'Profile setup'),
                      textAlign: TextAlign.center,
                      style: tt.labelMedium?.copyWith(
                        color: c.inkMuted,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                  if (showSkip)
                    TextButton(
                      onPressed: onSkip,
                      child: Text(
                        t(context, 'Skip'),
                        style: tt.labelMedium?.copyWith(color: c.crimson),
                      ),
                    )
                  else
                    const SizedBox(width: 48),
                ],
              ),
            ),
            Divider(height: 1, color: c.divider),
            // ----- Scrollable body -----
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        Text(
                          stepLabel,
                          style: tt.labelSmall?.copyWith(
                            color: c.crimson,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.2,
                          ),
                        ),
                        Text(
                          tag,
                          style: tt.labelSmall?.copyWith(
                            color: c.hint,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      title,
                      style: tt.displaySmall?.copyWith(color: c.ink),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      subtitle,
                      style: tt.bodyMedium?.copyWith(color: c.inkMuted),
                    ),
                    const SizedBox(height: 24),
                    content,
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
            // ----- Pinned footer -----
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  footer,
                  if (footerCaption != null) ...<Widget>[
                    const SizedBox(height: 10),
                    Text(
                      footerCaption!,
                      textAlign: TextAlign.center,
                      style: tt.bodySmall?.copyWith(color: c.hint),
                    ),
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
