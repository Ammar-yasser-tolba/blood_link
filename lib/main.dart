import 'dart:async';

import 'package:blood_link/core/firebase_options.dart';
import 'package:blood_link/features/auth/presentation/screens/splash_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import 'core/theme/bl_theme.dart';
import 'features/account/presentation/providers/locale_provider.dart';
import 'features/notifications/presentation/services/in_app_banner.dart';
import 'features/notifications/presentation/services/in_app_notifier.dart';
import 'features/account/presentation/providers/theme_provider.dart';
import 'features/auth/presentation/providers/user_provider.dart';
import 'features/notifications/data/services/app_prefs.dart';
import 'features/assistant/domain/services/assistant_nav_tracker.dart';
import 'features/auth/data/services/auth_service.dart';
import 'features/requests/data/services/blood_data_provider.dart';
import 'features/notifications/data/services/push_service.dart';
import 'features/auth/data/services/user_service.dart';
import 'features/notifications/data/services/weekly_digest_service.dart';
import 'features/assistant/presentation/widgets/assistant_floating_button.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  await AppPrefs.init();
  // Safety: never start "logged in" without a real Firebase user.
  // Firebase restores the persisted session asynchronously, so a bare
  // `currentUser == null` check here can wipe a LEGIT session's cache —
  // wait for the first auth-state emission (bounded) before deciding.
  if (AppPrefs.loggedIn && !AuthService.isSignedIn) {
    // Tri-state: true = Firebase emitted a definitive answer, false =
    // the 5 s wait timed out and we DON'T know yet — in that case the
    // persisted flag must be kept (clearing it would log out a legit
    // user on a slow restore).
    bool definitive = false;
    User? restored;
    try {
      restored = await FirebaseAuth.instance
          .authStateChanges()
          .first
          .timeout(const Duration(seconds: 5));
      definitive = true;
    } catch (_) {
      restored = FirebaseAuth.instance.currentUser;
      definitive = restored != null;
    }
    if (definitive &&
        AppPrefs.loggedIn &&
        restored == null &&
        FirebaseAuth.instance.currentUser == null) {
      await AppPrefs.setLoggedIn(false);
      await AppPrefs.clearProfileCache();
    }
  }
  runApp(const BloodLink());
}

/// Root navigator key — lets the app-level notification listener open
/// targets and show banners regardless of which screen/tab is on top.
final GlobalKey<NavigatorState> appNavigatorKey =
    GlobalKey<NavigatorState>();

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
        ChangeNotifierProvider<ThemeProvider>(
          create: (_) => ThemeProvider(),
        ),
        ChangeNotifierProvider<BloodDataProvider>(
          create: (_) => BloodDataProvider(),
        ),
      ],
      child: _AuthSync(
        child: Consumer2<LocaleProvider, ThemeProvider>(
          builder: (context, localeProvider, themeProvider, _) {
            return MaterialApp(
              title: 'Blood Link',
              navigatorKey: appNavigatorKey,
              navigatorObservers: <NavigatorObserver>[
                AssistantRouteObserver(),
              ],
              debugShowCheckedModeBanner: false,
              theme: BlTheme.light(),
              darkTheme: BlTheme.dark(),
              themeMode: themeProvider.mode,
              // English + Arabic; Arabic resolves to RTL through
              // GlobalWidgetsLocalizations' text direction.
              locale: localeProvider.locale,
              supportedLocales: const <Locale>[
                Locale('ar'),
                Locale('en'),
              ],
              localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              // Guard against oversized system font scales: clamp the whole
              // app to 1.3 so layouts stay intact on devices set higher.
              builder: (BuildContext context, Widget? child) {
                final MediaQueryData mq = MediaQuery.of(context);
                final double scale =
                    mq.textScaler.scale(1.0).clamp(1.0, 1.3);
                return MediaQuery(
                  data: mq.copyWith(
                    textScaler: TextScaler.linear(scale),
                  ),
                  child: _NotifierStarter(
                    child: Stack(
                      children: <Widget>[
                        child ?? const SizedBox.shrink(),
                        const AssistantFloatingButton(),
                      ],
                    ),
                  ),
                );
              },
              home: const SplashScreen(),
            );
          },
        ),
      ),
    );
  }
}

/// Lives below [MultiProvider] so it can read [UserProvider]. Subscribes to
/// Firebase auth state once: on sign-in loads the profile, on sign-out clears
/// it, and keeps the persisted logged-in flag in sync.
class _AuthSync extends StatefulWidget {
  const _AuthSync({required this.child});

  final Widget child;

  @override
  State<_AuthSync> createState() => _AuthSyncState();
}

class _AuthSyncState extends State<_AuthSync> {
  StreamSubscription<User?>? _authSub;

  @override
  void initState() {
    super.initState();
    _authSub = FirebaseAuth.instance.authStateChanges().listen((User? user) {
      if (!mounted) return;
      final UserProvider provider =
          Provider.of<UserProvider>(context, listen: false);
      if (user != null) {
        AppPrefs.setLoggedIn(true);
        UserService.loadCurrentUser(provider);
      } else {
        AppPrefs.setLoggedIn(false);
        provider.clear();
      }
    });
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Starts the app-level notification banner listener once. Lives inside
/// MaterialApp's builder so its context has Localizations + providers,
/// and stays mounted for the whole session regardless of tab switches.
class _NotifierStarter extends StatefulWidget {
  const _NotifierStarter({required this.child});

  final Widget child;

  @override
  State<_NotifierStarter> createState() => _NotifierStarterState();
}

class _NotifierStarterState extends State<_NotifierStarter> {
  @override
  void initState() {
    super.initState();
    InAppBanner.navigatorKey = appNavigatorKey;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      InAppNotifier.start(context);
      // FCM UI hooks — push_service (data layer) must not import
      // presentation code, so foreground display + tap routing are
      // injected here from the presentation side.
      PushService.onForegroundMessage = InAppNotifier.handleForegroundPush;
      PushService.onPushOpen = InAppNotifier.openPushData;
      // FCM: permission prompt + token upload + message listeners.
      // Fire-and-forget — push is best-effort and must never block UI.
      unawaited(PushService.init());
      // T8: weekly digest — delayed so the profile finishes loading and
      // it never races the splash/onboarding flow.
      Future<void>.delayed(const Duration(seconds: 5), () {
        // This State's context sits ABOVE MaterialApp's Navigator —
        // showDialog needs a descendant context, so prefer the
        // navigator's own context once it exists.
        final BuildContext? ctx = appNavigatorKey.currentContext;
        if (mounted && ctx != null && ctx.mounted) {
          WeeklyDigestService.maybeShow(ctx);
        }
      });
    });
  }

  @override
  void dispose() {
    InAppNotifier.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
