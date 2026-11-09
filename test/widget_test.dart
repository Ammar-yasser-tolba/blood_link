import 'package:flutter_test/flutter_test.dart';

import 'package:blood_link/app.dart';

void main() {
  testWidgets('Login screen is the app entry point', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const BloodLinkApp());

    expect(find.text('Welcome to Blood Link!'), findsOneWidget);
    expect(find.text('Login'), findsWidgets);
  });
}
