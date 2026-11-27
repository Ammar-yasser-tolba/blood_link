import 'package:blood_link/core/app_colors.dart';
import 'package:blood_link/models/welcome_model.dart';
import 'package:blood_link/l10n/app_strings.dart';
import 'package:blood_link/navigation/app_navigator.dart';
import 'package:blood_link/screens/login_screen.dart';
import 'package:blood_link/services/app_prefs.dart';
import 'package:blood_link/widgets/elevated_button_widget.dart';
import 'package:flutter/material.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';

class Welcome extends StatefulWidget {
  const Welcome({super.key});

  @override
  State<Welcome> createState() => _WelcomeState();
}

class _WelcomeState extends State<Welcome> {
  final List<OnboardingModel> onboardingItems = const [
    OnboardingModel(
      imageAsset: 'assets/welcome_images/hero_illustration_hq.png',
      title: 'Donate Blood',
      description:
          "Your blood donation makes a real difference in someone's life.\n"
          'Join us today and help save lives with just a simple step.',
    ),
    OnboardingModel(
      imageAsset: 'assets/welcome_images/Groups_hq.png',
      title: 'Save Lifes',
      description:
          'A single blood donation can give a second chance at life to patients\n'
          'and emergency cases in urgent need.',
    ),
    OnboardingModel(
      imageAsset: 'assets/welcome_images/Image_hq.png',
      title: 'Get Connect Community',
      description:
          'Become part of a connected community that links donors with those\n'
          'in urgent need of blood quickly and easily.',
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

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    final screenHeight = screenSize.height;
    final screenWidth = screenSize.width;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: screenWidth * 0.05),
            child: Column(
              children: [
                Padding(
                  padding: EdgeInsets.symmetric(vertical: screenHeight * 0.02),
                  child: Row(
                    children: [
                      const Spacer(),
                      TextButton(
                        onPressed: _goToLogin,
                        child: Text(
                          t(context, 'Skip'),
                          style: TextStyle(color: Colors.black, fontSize: 17),
                        ),
                      ),
                    ],
                  ),
                ),

                SizedBox(
                  height: screenHeight * 0.48,
                  child: PageView.builder(
                    controller: controller,
                    itemCount: onboardingItems.length,
                    onPageChanged: (value) {
                      setState(() {
                        currentPage = value;
                      });
                    },
                    itemBuilder: (context, index) {
                      final item = onboardingItems[index];
                      return Column(
                        children: [
                          // Flexible image: shrinks on small screens instead
                          // of overflowing the page.
                          Expanded(
                            child: Image.asset(
                              item.imageAsset,
                              fit: BoxFit.contain,
                            ),
                          ),
                          SizedBox(height: screenHeight * 0.02),
                          Text(
                            t(context, item.title),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.black,
                              fontWeight: FontWeight.bold,
                              fontSize: 20,
                            ),
                          ),
                          SizedBox(height: screenHeight * 0.01),
                          Text(
                            t(context, item.description),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.grey,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),

                SizedBox(height: screenHeight * 0.03),

                Center(
                  child: SmoothPageIndicator(
                    controller: controller,
                    count: onboardingItems.length,
                    effect: ExpandingDotsEffect(
                      dotHeight: 8,
                      dotWidth: 8,
                      activeDotColor: AppColors.primary,
                    ),
                  ),
                ),

                SizedBox(height: screenHeight * 0.05),

                CustomElevatedButton(
                  controller: controller,
                  currentPage: currentPage,
                  totalPages: onboardingItems.length,
                  screenHeight: screenHeight,
                ),
                SizedBox(height: screenHeight * 0.02),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
