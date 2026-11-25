import 'package:blood_link/firebase_options.dart';
import 'package:blood_link/screens/splash_screen.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import 'core/auth_session.dart';
import 'providers/locale_provider.dart';
import 'providers/user_provider.dart';
import 'services/app_prefs.dart';
import 'services/auth_service.dart';
import 'services/user_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  await AppPrefs.init();
  AuthSession.restore();
  // Safety: never start "logged in" without a real Firebase user.
  if (AppPrefs.loggedIn && !AuthService.isSignedIn) {
    await AppPrefs.setLoggedIn(false);
    await AppPrefs.clearProfileCache();
  }
  runApp(const BloodLink());
}

class BloodLink extends StatelessWidget {
  const BloodLink({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: <SingleChildWidget>[
        ChangeNotifierProvider<UserProvider>(create: (_) => UserProvider()),
        ChangeNotifierProvider<LocaleProvider>(
          create: (_) => LocaleProvider(),
        ),
      ],
      child: Consumer<LocaleProvider>(
        builder: (context, localeProvider, _) {
          // Load the signed-in user's profile once providers exist.
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (AuthService.isSignedIn) {
              UserService.loadCurrentUser(
                context.read<UserProvider>(),
              );
            }
          });
          return MaterialApp(
            title: 'Blood Link',
            debugShowCheckedModeBanner: false,
            theme: ThemeData(
              useMaterial3: true,
              colorSchemeSeed: const Color(0xFFFF4747),
            ),
            // English + Arabic; Arabic resolves to RTL through
            // GlobalWidgetsLocalizations' text direction.
            locale: localeProvider.locale,
            supportedLocales: const <Locale>[
              Locale('en'),
              Locale('ar'),
            ],
            localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: const SplashScreen(),
          );
        },
      ),
    );
  }
}
