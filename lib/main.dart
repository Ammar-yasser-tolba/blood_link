import 'package:blood_link/screens/splash_screen.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/auth_session.dart';
import 'providers/user_provider.dart';
import 'services/app_prefs.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppPrefs.init();
  AuthSession.restore();
  runApp(const BloodLink());
}

class BloodLink extends StatelessWidget {
  const BloodLink({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => UserProvider(),
      child: MaterialApp(
        title: 'Blood Link',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          colorSchemeSeed: const Color(0xFFFF4747),
        ),
        home: const SplashScreen(),
      ),
    );
  }
}
