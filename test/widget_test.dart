import 'package:blood_link/main.dart';
import 'package:blood_link/screens/splash_screen.dart';
import 'package:blood_link/screens/welcome_screen.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('starts on the splash screen and opens onboarding', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const BloodLink());

    expect(find.byType(SplashScreen), findsOneWidget);

    // The splash waits 3 seconds before replacing itself with onboarding.
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    expect(find.byType(Welcome), findsOneWidget);
    expect(find.text('Donate Blood'), findsOneWidget);
  });
}
