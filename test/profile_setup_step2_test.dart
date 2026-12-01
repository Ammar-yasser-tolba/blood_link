import 'package:blood_link/core/theme/bl_theme.dart';
import 'package:blood_link/features/auth/presentation/providers/user_provider.dart';
import 'package:blood_link/features/account/presentation/screens/profile_setup/profile_setup_step2_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

/// Reproduces the reported bug: the About-yourself field must render
/// BELOW the donate selector (its designed slot), not at the top.
void main() {
  testWidgets('About field sits below donate selector',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider<UserProvider>.value(
        value: UserProvider(),
        child: MaterialApp(
          theme: BlTheme.light(),
          home: const ProfileSetupStep2Screen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Any layout exception (e.g. infinite-height expands) fails the test.
    expect(tester.takeException(), isNull);

    final Finder donateLabel = find.text('I WANT TO DONATE BLOOD');
    final Finder aboutLabel = find.text('ABOUT YOURSELF');
    expect(donateLabel, findsOneWidget);
    expect(aboutLabel, findsOneWidget);

    final double donateBottom =
        tester.getBottomLeft(donateLabel).dy;
    final double aboutTop = tester.getTopLeft(aboutLabel).dy;
    expect(
      aboutTop,
      greaterThan(donateBottom),
      reason: 'About label ($aboutTop) must be below the donate '
          'selector ($donateBottom)',
    );
  });
}
