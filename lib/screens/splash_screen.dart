import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../core/auth_session.dart';
import '../services/app_prefs.dart';
import 'home/home_screen.dart';
import '../navigation/app_navigator.dart';
import 'login_screen.dart';
import 'welcome_screen.dart';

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
    _timer = Timer(const Duration(seconds: 2), () {
      if (!mounted) return;
      // Flow 00: already logged in -> Home (14.2); otherwise onboarding,
      // whose Get Started / Skip leads to Sign In (05).
      if (AuthSession.isLoggedIn) {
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
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final screenHeight = constraints.maxHeight;
            final screenWidth = constraints.maxWidth;

            return SingleChildScrollView(
              child: SizedBox(
                height: screenHeight,
                width: screenWidth,
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Image.asset(
                        'assets/logo/logo_small_hq.png',
                        width: screenWidth * 0.35,
                        fit: BoxFit.contain,
                      ),
                      const SizedBox(height: 10),
                      SvgPicture.asset(
                        'assets/logo/Blood Link.svg',
                        width: 200,
                        fit: BoxFit.contain,
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
