import 'package:blood_link/core/app_router.dart';
import 'package:blood_link/core/user_provider.dart';
import 'package:blood_link/main.dart';
import 'package:blood_link/screens/forget_password.dart';
import 'package:blood_link/screens/login_screen.dart';
import 'package:blood_link/screens/profile_basic_info.dart';
import 'package:blood_link/screens/profile_setup.dart';
import 'package:blood_link/screens/splash_screen.dart';
import 'package:blood_link/screens/welcome_screen.dart';
import 'package:blood_link/widgets/profile_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

Widget _appAt(Widget home) {
  return ChangeNotifierProvider(
    create: (_) => UserProvider(),
    child: MaterialApp(
      home: home,
      routes: AppRouter.routes,
      onGenerateRoute: AppRouter.onGenerateRoute,
    ),
  );
}

void main() {
  testWidgets('starts on the splash screen and opens onboarding', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const BloodLink());
    await tester.pumpAndSettle();

    expect(find.byType(SplashScreen), findsOneWidget);

    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    expect(find.byType(Welcome), findsOneWidget);
    expect(find.text('Donate Blood'), findsOneWidget);
  });

  testWidgets('Login and Sign Up links move between the two screens', (
    tester,
  ) async {
    await tester.pumpWidget(_appAt(const LoginScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Welcome to Blood Link!'), findsOneWidget);

    await tester.ensureVisible(find.text('Signup'));
    await tester.tap(find.text('Signup'));
    await tester.pumpAndSettle();
    expect(find.text('Create an account'), findsOneWidget);

    await tester.ensureVisible(find.text('Login'));
    await tester.tap(find.text('Login'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome to Blood Link!'), findsOneWidget);
  });

  testWidgets('Sign Up writes to the shared user and opens Profile Setup', (
    tester,
  ) async {
    await tester.pumpWidget(_appAt(const LoginScreen()));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Signup'));
    await tester.tap(find.text('Signup'));
    await tester.pumpAndSettle();

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'Mona Ali');
    await tester.enterText(fields.at(1), '01012345678');
    await tester.enterText(fields.at(2), 'Password1!');

    await tester.ensureVisible(find.text('Sign Up'));
    await tester.tap(find.text('Sign Up'));
    await tester.pumpAndSettle();

    expect(find.byType(ProfileSetupScreen), findsOneWidget);
    expect(find.text('Profile Setup'), findsOneWidget);

    final profileFields = find.byType(TextField);
    expect(
      tester.widget<TextField>(profileFields.at(0)).controller?.text,
      'Mona Ali',
    );
    expect(
      tester.widget<TextField>(profileFields.at(1)).controller?.text,
      '01012345678',
    );

    final users = Provider.of<UserProvider>(
      tester.element(find.byType(ProfileSetupScreen)),
      listen: false,
    );
    expect(users.user.name, 'Mona Ali');
    expect(users.user.mobileNumber, '01012345678');

    final nextButton = tester.widget<ElevatedButton>(
      find.widgetWithText(ElevatedButton, 'Next'),
    );
    expect(nextButton.onPressed, isNull);
  });

  testWidgets('Profile Setup reacts to changes in the global user state', (
    tester,
  ) async {
    final users = UserProvider();

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: users,
        child: const MaterialApp(home: ProfileSetupScreen()),
      ),
    );
    await tester.pumpAndSettle();

    users.updateName('Nour');
    users.updateMobileNumber('01123456789');
    users.updateBloodGroup('O+');
    users.updateCountry('Egypt');
    users.updateCity('Cairo');
    await tester.pump();

    final fields = find.byType(TextField);
    expect(tester.widget<TextField>(fields.at(0)).controller?.text, 'Nour');
    expect(
      tester.widget<TextField>(fields.at(1)).controller?.text,
      '01123456789',
    );
    expect(find.text('O+'), findsOneWidget);
    expect(find.text('Egypt'), findsOneWidget);
    expect(find.text('Cairo'), findsOneWidget);

    final nextButton = tester.widget<ElevatedButton>(
      find.widgetWithText(ElevatedButton, 'Next'),
    );
    expect(nextButton.onPressed, isNotNull);
  });

  testWidgets('Profile form can be completed through the UI', (tester) async {
    tester.view.physicalSize = const Size(375, 919);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => UserProvider(),
        child: const MaterialApp(home: ProfileSetupScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).at(0), 'Mona Ali');
    await tester.enterText(find.byType(TextField).at(1), '01012345678');

    await tester.tap(find.text('Blood group'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('O+').last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Select country'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Egypt').last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Select city'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cairo').last);
    await tester.pumpAndSettle();

    final nextButton = tester.widget<ElevatedButton>(
      find.widgetWithText(ElevatedButton, 'Next'),
    );
    expect(nextButton.onPressed, isNotNull);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.byType(ProfileBasicInfoScreen), findsOneWidget);
    expect(find.text('Basic Information'), findsOneWidget);
  });

  testWidgets('Forget Password passes the shared number to verification', (
    tester,
  ) async {
    await tester.pumpWidget(_appAt(const ForgetPasswordScreen()));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), '01098765432');
    await tester.tap(find.text('Send'));
    await tester.pumpAndSettle();

    expect(find.text('Verification Code'), findsOneWidget);
    expect(
      find.textContaining('01098765432', findRichText: true),
      findsOneWidget,
    );
  });

  testWidgets('Profile Setup fits the design metrics and small screens', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(375, 919);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => UserProvider(),
        child: const MaterialApp(home: ProfileSetupScreen()),
      ),
    );
    await tester.pumpAndSettle();

    final textFields = find.byType(TextField);
    final firstFieldBox = find
        .ancestor(of: textFields.at(0), matching: find.byType(Container))
        .first;
    final secondFieldBox = find
        .ancestor(of: textFields.at(1), matching: find.byType(Container))
        .first;
    expect(tester.getSize(firstFieldBox).height, 40);
    expect(tester.getSize(secondFieldBox).height, 40);

    final dropdownBox = find
        .descendant(
          of: find.byType(LabeledDropdownField<String>).first,
          matching: find.byType(Container),
        )
        .first;
    expect(tester.getSize(dropdownBox).height, 44);
    expect(tester.takeException(), isNull);

    tester.view.physicalSize = const Size(375, 500);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(SingleChildScrollView), findsOneWidget);
  });
}
