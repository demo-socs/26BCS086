import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:rainwater_calculator/app.dart';

void main() {
  testWidgets('Welcome flow opens login screen with email, password, and options',
      (tester) async {
    await tester.pumpWidget(const LanelessApp());
    await tester.pumpAndSettle();

    expect(find.text('Laneless'), findsOneWidget);
    expect(find.bySemanticsLabel('Laneless logo'), findsOneWidget);
    expect(find.text('Get Started'), findsOneWidget);

    await tester.tap(find.text('Get Started'));
    await tester.pumpAndSettle();

    expect(find.text('Sign in to your account'), findsOneWidget);
    expect(find.text('Email address'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.text('Google'), findsOneWidget);
    expect(find.text('Apple'), findsOneWidget);
    expect(find.text('Continue with Phone Number'), findsOneWidget);
    expect(find.text('Continue as guest'), findsOneWidget);

    // Submitting empty form shows validation messages.
    await tester.ensureVisible(find.text('Sign In'));
    await tester.tap(find.text('Sign In'));
    await tester.pumpAndSettle();
    expect(find.text('Please enter your email address'), findsOneWidget);
    expect(find.text('Please enter your password'), findsOneWidget);

    // Entering valid credentials signs in to ready screen.
    await tester.enterText(
      find.byType(TextFormField).at(0),
      'driver@laneless.app',
    );
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'secret123',
    );
    await tester.ensureVisible(find.text('Sign In'));
    await tester.tap(find.text('Sign In'));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();

    expect(find.text('Welcome, driver@laneless.app'), findsOneWidget);
  });
}
