import 'package:blood_link/core/app_colors.dart';
import 'package:blood_link/l10n/app_strings.dart';
import 'package:blood_link/navigation/app_navigator.dart';
import 'package:blood_link/screens/login_screen.dart';
import 'package:blood_link/services/app_prefs.dart';
import 'package:flutter/material.dart';

class CustomElevatedButton extends StatelessWidget {
  final PageController controller;
  final int currentPage;
  final int totalPages;
  final double screenHeight;
  final String? customText;

  const CustomElevatedButton({
    super.key,
    required this.controller,
    required this.currentPage,
    required this.totalPages,
    required this.screenHeight,
    this.customText,
  });

  @override
  Widget build(BuildContext context) {
    final isLastPage = currentPage == totalPages - 1;
    final buttonText = customText ?? (isLastPage ? 'Get Started' : 'Next');

    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        onPressed: () {
          if (isLastPage) {
            AppPrefs.markOnboardingSeen();
            AppNavigator.pushReplacement(context, const LoginScreen());
          } else {
            controller.nextPage(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeInSine,
            );
          }
        },
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: screenHeight * 0.015),
          child: Text(
            t(context, buttonText),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}
