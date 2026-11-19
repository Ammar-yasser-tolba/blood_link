import 'package:blood_link/screens/splash_screen.dart';
import 'package:flutter/material.dart';

void main() {
  runApp(const BloodLink());
}

class BloodLink extends StatelessWidget {
  const BloodLink({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Blood Link',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFFFF4747),
      ),
      home: const SplashScreen(),
    );
  }
}
