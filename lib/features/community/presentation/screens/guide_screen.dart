import 'package:flutter/material.dart';

import '../../../../core/theme/bl_colors.dart';
import '../../../../core/theme/bl_theme.dart';
import '../../../../l10n/app_strings.dart';
import '../../../notifications/data/services/app_prefs.dart';
import '../../../../core/widgets/bl/bl_card.dart';
import '../../../../core/widgets/bl/bl_top_bar.dart';

/// T14: optional "How donating works" beginner guide — four short steps
/// with illustrations. Reached from the Home card (first-time users) and
/// from empty states; dismissing marks it seen in AppPrefs.
class BeginnerGuideScreen extends StatelessWidget {
  const BeginnerGuideScreen({super.key});

  static const List<({IconData icon, String title, String body})> _steps =
      <({IconData icon, String title, String body})>[
    (
      icon: Icons.search,
      title: 'Find a request',
      body:
          'Browse blood requests near you and filter by governorate and blood group.',
    ),
    (
      icon: Icons.quiz_outlined,
      title: 'Check eligibility & pledge',
      body:
          'Answer the quick readiness quiz, then pledge the units you can give.',
    ),
    (
      icon: Icons.hotel_outlined,
      title: 'Prepare & donate',
      body:
          'Rest well, eat a healthy meal and bring your ID to the donation.',
    ),
    (
      icon: Icons.favorite_outline,
      title: 'Track & help',
      body:
          'Mark yourself on the way, and after donating you can log your health values.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            BlTopBar(title: t(context, 'How donating works')),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                children: <Widget>[
                  // Illustration from existing assets — no placeholder.
                  ClipRRect(
                    borderRadius: BorderRadius.circular(BlTheme.radiusCard),
                    child: Image.asset(
                      'assets/welcome_images/hero_illustration_hq.png',
                      height: 160,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Container(
                        height: 160,
                        color: c.primarySoft,
                        child: Icon(Icons.bloodtype,
                            size: 56, color: c.crimson),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  for (int i = 0; i < _steps.length; i++) ...<Widget>[
                    if (i > 0) const SizedBox(height: 12),
                    BlCard(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: c.primarySoft,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(_steps[i].icon,
                                size: 22, color: c.crimson),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  '${i + 1}. ${t(context, _steps[i].title)}',
                                  style: tt.titleSmall?.copyWith(
                                    color: c.ink,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  t(context, _steps[i].body),
                                  style:
                                      tt.bodyMedium?.copyWith(color: c.inkMuted),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: c.crimson,
                  foregroundColor: c.onPrimary,
                  minimumSize: const Size.fromHeight(50),
                  shape: RoundedRectangleBorder(
                    borderRadius:
                        BorderRadius.circular(BlTheme.radiusField),
                  ),
                ),
                onPressed: () {
                  AppPrefs.markGuideSeen();
                  Navigator.of(context).maybePop();
                },
                child: Text(t(context, 'Got it')),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
