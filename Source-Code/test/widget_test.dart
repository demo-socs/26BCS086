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

    // Entering valid credentials opens the driver profile.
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

    expect(find.text('Driver Profile'), findsOneWidget);
    expect(find.text('driver@laneless.app'), findsOneWidget);
    expect(find.text('Driving Experience'), findsOneWidget);
    expect(find.text('Personal Details'), findsOneWidget);
    expect(find.text('Years Driving'), findsOneWidget);
    expect(find.text('Total Distance'), findsOneWidget);
    expect(find.text('Safe Trips'), findsOneWidget);
  });

  testWidgets('Registration form populates profile and vehicle owner',
      (tester) async {
    await tester.pumpWidget(const LanelessApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Get Started'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Create account'));
    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();

    expect(find.text('Create your account'), findsOneWidget);
    expect(find.text('Full name'), findsOneWidget);
    expect(find.text('Email address'), findsOneWidget);
    expect(find.text('Phone number'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);

    // Submitting empty form displays required field and terms errors.
    await tester.ensureVisible(find.text('Create Account'));
    await tester.tap(find.text('Create Account'));
    await tester.pumpAndSettle();

    expect(find.text('Please enter your full name'), findsOneWidget);
    expect(find.text('Please enter your email address'), findsOneWidget);
    expect(find.text('Please enter your phone number'), findsOneWidget);
    expect(find.text('Please create a password'), findsOneWidget);
    expect(find.text('Please accept the terms to continue'), findsOneWidget);

    // Filling valid details and accepting terms proceeds to driver profile.
    await tester.enterText(find.byType(TextFormField).at(0), 'Jordan Lee');
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'jordan@laneless.app',
    );
    await tester.enterText(find.byType(TextFormField).at(2), '+1 555 010 2030');
    await tester.enterText(find.byType(TextFormField).at(3), 'SafeLane1!');
    await tester.pumpAndSettle();

    expect(find.text('Strong'), findsOneWidget);

    await tester.ensureVisible(find.byType(Checkbox));
    await tester.tap(find.byType(Checkbox));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Create Account'));
    await tester.tap(find.text('Create Account'));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();

    expect(find.text('Driver Profile'), findsOneWidget);
    expect(find.text('Jordan Lee'), findsOneWidget);
    expect(find.text('jordan@laneless.app'), findsOneWidget);
    expect(find.text('+1 555 010 2030'), findsOneWidget);

    // Switch to Vehicle tab and verify vehicle name, model, and registration.
    await tester.tap(find.text('Vehicle'));
    await tester.pumpAndSettle();

    expect(find.text('Vehicle Info'), findsOneWidget);
    expect(find.text('Trailblazer SUV'), findsWidgets);
    expect(find.text('Toyota Hyryder V Hybrid • 2024'), findsOneWidget);
    expect(find.text('KA-03-MN-4821'), findsWidgets);
    expect(find.text('Registration Details'), findsOneWidget);
    expect(find.text('Jordan Lee'), findsOneWidget);
    expect(find.text('Compliance & Safety'), findsOneWidget);
  });
}
