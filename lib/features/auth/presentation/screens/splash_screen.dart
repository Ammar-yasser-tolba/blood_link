import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/bl_colors.dart';
import '../../../notifications/data/services/app_prefs.dart';
import '../../data/services/auth_service.dart';
import '../../../community/presentation/screens/home/home_screen.dart';
import '../../../../core/navigation/app_navigator.dart';
import 'login_screen.dart';
import 'welcome_screen.dart';
import '../../../donors/presentation/widgets/blood_drop.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    // Firebase restores the persisted session asynchronously; wait for the
    // first auth-state event (with a timeout fallback) so the routing
    // decision uses the real signed-in state.
    _timer = Timer(const Duration(seconds: 2), () async {
      if (!mounted) return;
      bool signedIn = FirebaseAuth.instance.currentUser != null;
      try {
        final User? user = await FirebaseAuth.instance
            .authStateChanges()
            .first
            .timeout(const Duration(seconds: 4));
        signedIn = user != null;
      } catch (_) {
        // Timeout/error: fall back to the synchronous check above.
      }
      if (!mounted) return;
      // Zombie-session guard: force a token refresh. If the account was
      // deleted/disabled server-side the refresh throws — drop the stale
      // session and route to Login instead of letting the app act
      // logged-in with a dead account.
      if (signedIn) {
        try {
          await FirebaseAuth.instance.currentUser
              ?.getIdToken(true);
        } catch (_) {
          // AuthService.signOut also clears the persisted logged-in flag
          // and profile cache — a bare Firebase signOut leaves zombie
          // prefs behind.
          try {
            await AuthService.signOut();
          } catch (_) {}
          if (!mounted) return;
          AppNavigator.pushReplacement(context, const LoginScreen());
          return;
        }
      }
      if (!mounted) return;
      // Flow 00: already logged in -> Home (14.2); otherwise onboarding,
      // whose Get Started / Skip leads to Sign In (05).
      if (signedIn) {
        AppNavigator.resetTo(context, const HomeScreen());
      } else if (AppPrefs.onboardingSeen) {
        AppNavigator.pushReplacement(context, const LoginScreen());
      } else {
        AppNavigator.pushReplacement(context, const Welcome());
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[c.splashTop, c.splashBottom],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: <Widget>[
                  const Spacer(flex: 4),
                  // Emblem: bright-red circle with a white blood drop.
                  Container(
                    width: 104,
                    height: 104,
                    decoration: BoxDecoration(
                      color: c.splashBadge,
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: BloodDrop(
                        width: 44,
                        height: 52,
                        color: c.surface,
                      ),
                    ),
                  ),
                  const SizedBox(height: 48),
                  Text(
                    'Blood Link',
                    style: Theme.of(context).textTheme.displaySmall?.copyWith(
                          color: c.splashTitle,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5,
                        ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Donate blood. Save lives.',
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: c.splashMuted,
                        ),
                  ),
                  const Spacer(flex: 5),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 24),
                    child: Text(
                      'CAIRO.EGYPT',
                      style: Theme.of(context)
                          .textTheme
                          .labelMedium
                          ?.copyWith(
                            color: c.splashMuted,
                            letterSpacing: 2.5,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ),
            ],
          ),
        ),
      ),
    );
  }
}
