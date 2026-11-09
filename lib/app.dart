import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'providers/user_provider.dart';
import 'routes/app_routes.dart';
import 'screens/login_screen.dart';

class BloodLinkApp extends StatelessWidget {
  const BloodLinkApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<UserProvider>(
      create: (BuildContext context) => UserProvider(),
      child: MaterialApp(
        title: 'BloodLink',
        debugShowCheckedModeBanner: false,
        // The auth screens keep their original look (no global theme), while
        // each new home/profile route applies buildAppTheme locally.
        home: const LoginScreen(),
        routes: AppRoutes.routes,
      ),
    );
  }
}
