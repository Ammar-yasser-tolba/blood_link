import 'package:flutter/material.dart';

import '../../../../core/theme/bl_colors.dart';
import '../../../../core/theme/bl_theme.dart';
import '../../../../l10n/app_strings.dart';
import '../../../../core/navigation/app_navigator.dart';
import '../../../notifications/data/services/app_prefs.dart';
import '../../../donors/presentation/widgets/blood_drop.dart';
import 'login_screen.dart';

class Welcome extends StatefulWidget {
  const Welcome({super.key});

  @override
  State<Welcome> createState() => _WelcomeState();
}

class _WelcomeState extends State<Welcome> {
  static const List<({String title, String description})> onboardingItems =
      <({String title, String description})>[
    (
      title: 'Donate Blood',
      description:
          'One donation can save up to three lives. Find a request near you and show up for someone today.',
    ),
    (
      title: 'Save Lives',
      description:
          'Real requests from real hospitals in Cairo, Giza and Alexandria - updated live, minute by minute.',
    ),
    (
      title: 'Get Connected',
      description:
          'Chat with the family who needs you, follow the donation, and join a community that gives back.',
    ),
  ];

  final PageController controller = PageController();
  int currentPage = 0;

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  void _goToLogin() {
    AppPrefs.markOnboardingSeen();
    AppNavigator.pushReplacement(context, const LoginScreen());
  }

  void _onBottomAction() {
    if (currentPage >= onboardingItems.length - 1) {
      _goToLogin();
    } else {
      controller.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    final bool isLast = currentPage >= onboardingItems.length - 1;
    final bool rtl = Directionality.of(context) == TextDirection.rtl;

    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(
        child: Column(
          children: <Widget>[
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: Padding(
                padding: const EdgeInsetsDirectional.only(end: 20, top: 8),
                child: TextButton(
                  onPressed: _goToLogin,
                  child: Text(
                    t(context, 'Skip'),
                    style: tt.bodyLarge?.copyWith(
                      color: c.ink,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: controller,
                itemCount: onboardingItems.length,
                onPageChanged: (value) => setState(() => currentPage = value),
                itemBuilder: (context, index) {
                  final item = onboardingItems[index];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Column(
                      children: <Widget>[
                        Expanded(
                          child: Center(
                            child: _OnboardingArt(index: index),
                          ),
                        ),
                        Text(
                          '0${index + 1}-0${onboardingItems.length}',
                          style: tt.labelMedium?.copyWith(
                            color: c.hint,
                            letterSpacing: 1.5,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          t(context, item.title),
                          textAlign: TextAlign.center,
                          style: tt.headlineMedium?.copyWith(color: c.ink),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          t(context, item.description),
                          textAlign: TextAlign.center,
                          style: tt.bodyMedium?.copyWith(color: c.inkMuted),
                        ),
                        const SizedBox(height: 24),
                      ],
                    ),
                  );
                },
              ),
            ),
            // Full-width crimson action bar.
            Material(
              color: c.crimson,
              child: InkWell(
                onTap: _onBottomAction,
                child: SafeArea(
                  top: false,
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 60),
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Center(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Text(
                            t(context,
                                isLast ? 'Get Started' : 'Next'),
                            style: tt.labelLarge?.copyWith(
                              color: c.onPrimary,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Transform.scale(
                            scaleX: rtl ? -1 : 1,
                            child: Icon(
                              Icons.arrow_forward_rounded,
                              size: 18,
                              color: c.onPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Built illustration for each onboarding page (design mock-ups, not photos).
class _OnboardingArt extends StatelessWidget {
  const _OnboardingArt({required this.index});

  final int index;

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;

    switch (index) {
      case 0:
        return _ArtDonateBlood(c: c, tt: tt);
      case 1:
        return _ArtSaveLives(c: c, tt: tt);
      default:
        return _ArtGetConnected(c: c, tt: tt);
    }
  }
}

/// Page 1: big crimson drop + "3 units needed" card + "Donation completed".
class _ArtDonateBlood extends StatelessWidget {
  const _ArtDonateBlood({required this.c, required this.tt});

  final BlColors c;
  final TextTheme tt;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 300,
      child: Stack(
        clipBehavior: Clip.none,
        children: <Widget>[
          Center(
            child: BloodDrop(width: 170, height: 200, color: c.crimson),
          ),
          PositionedDirectional(
            start: 0,
            bottom: 10,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 10,
              ),
              decoration: BoxDecoration(
                color: c.surface,
                borderRadius: BorderRadius.circular(BlTheme.radiusField),
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: c.shadow,
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    t(context, '3 units needed'),
                    style: tt.labelMedium?.copyWith(
                      color: c.ink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    t(context, 'Kasr El Ainy'),
                    style: tt.bodySmall?.copyWith(color: c.hint),
                  ),
                ],
              ),
            ),
          ),
          PositionedDirectional(
            end: 0,
            top: 0,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 6,
              ),
              decoration: BoxDecoration(
                color: c.badgeOpenBg,
                borderRadius: BorderRadius.circular(BlTheme.radiusChip),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(Icons.check_circle_rounded,
                      size: 14, color: c.badgeOpenFg),
                  const SizedBox(width: 4),
                  Text(
                    t(context, 'Donation completed'),
                    style: tt.labelSmall?.copyWith(
                      color: c.badgeOpenFg,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Page 2: crimson circle + "1 donation / 3 lives" + chat card.
class _ArtSaveLives extends StatelessWidget {
  const _ArtSaveLives({required this.c, required this.tt});

  final BlColors c;
  final TextTheme tt;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 300,
      child: Stack(
        clipBehavior: Clip.none,
        children: <Widget>[
          Center(
            child: Container(
              width: 210,
              height: 210,
              decoration: BoxDecoration(
                color: c.crimson,
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Icon(
                  Icons.favorite_rounded,
                  size: 96,
                  color: c.surface,
                ),
              ),
            ),
          ),
          PositionedDirectional(
            start: 0,
            top: 6,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 6,
              ),
              decoration: BoxDecoration(
                color: c.badgeVerifiedBg,
                borderRadius: BorderRadius.circular(BlTheme.radiusChip),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    '${t(context, '1 donation')} · ${t(context, '3 lives')}',
                    style: tt.labelSmall?.copyWith(
                      color: c.badgeVerifiedFg,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
          PositionedDirectional(
            start: 0,
            bottom: 4,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 10,
              ),
              decoration: BoxDecoration(
                color: c.badgeUrgentBg,
                borderRadius: BorderRadius.circular(BlTheme.radiusField),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  CircleAvatar(
                    radius: 16,
                    backgroundColor: c.crimson,
                    child: Text(
                      'M',
                      style: tt.labelMedium?.copyWith(
                        color: c.onPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        t(context, 'Mona saved 2 lives'),
                        style: tt.labelMedium?.copyWith(
                          color: c.ink,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        t(context, '2h ago · Giza'),
                        style: tt.labelSmall?.copyWith(color: c.hint),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Page 3: donor avatar stack + "Rare group found" card.
class _ArtGetConnected extends StatelessWidget {
  const _ArtGetConnected({required this.c, required this.tt});

  final BlColors c;
  final TextTheme tt;

  @override
  Widget build(BuildContext context) {
    Widget avatar(String letter, Color color) => Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(color: c.surface, width: 3),
          ),
          alignment: Alignment.center,
          child: Text(
            letter,
            style: tt.titleMedium?.copyWith(
              color: c.onPrimary,
              fontWeight: FontWeight.w800,
            ),
          ),
        );

    return SizedBox(
      height: 300,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          Text(
            t(context, 'Ahmed is on his way'),
            style: tt.titleSmall?.copyWith(
              color: c.ink,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 64,
            child: Stack(
              alignment: Alignment.center,
              children: <Widget>[
                PositionedDirectional(start: 0, child: avatar('A', c.oxblood)),
                avatar('S', c.teal),
                PositionedDirectional(end: 0, child: avatar('K', c.amber)),
              ],
            ),
          ),
          const SizedBox(height: 28),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(BlTheme.radiusField),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: c.shadow,
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              children: <Widget>[
                Text(
                  t(context, 'Rare group found'),
                  style: tt.labelMedium?.copyWith(
                    color: c.ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  t(context, '14 donors near Nasr City'),
                  style: tt.bodySmall?.copyWith(color: c.hint),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
