import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:rainwater_calculator/app.dart';

void main() {
  testWidgets('Welcome flow opens login screen and lands on safety dashboard',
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

    // Entering valid credentials opens the Laneless dashboard.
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

    expect(find.text('Dashboard'), findsWidgets);
    expect(find.text('Ready to monitor'), findsOneWidget);
    expect(find.text('Safety Score'), findsOneWidget);
    expect(find.text('Recent Alerts'), findsOneWidget);
    expect(find.text('Progress'), findsOneWidget);

    // Starting a drive switches status to Active Assist.
    await tester.ensureVisible(find.text('Start Drive'));
    await tester.tap(find.text('Start Drive'));
    await tester.pumpAndSettle();
    expect(find.text('ACTIVE ASSIST'), findsOneWidget);
    expect(find.text('Lane assist active'), findsOneWidget);

    // Mark all alerts as read.
    await tester.ensureVisible(find.text('Mark all read'));
    await tester.tap(find.text('Mark all read'));
    await tester.pumpAndSettle();
    expect(find.text('Mark all read'), findsNothing);

    // Switch to Profile tab and verify driver details.
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Driver Profile'), findsOneWidget);
    expect(find.text('driver@laneless.app'), findsOneWidget);
  });

  testWidgets('Registration form populates dashboard, profile, and vehicle',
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

    // Filling valid details and accepting terms proceeds to dashboard.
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

    expect(find.text('Hello, Jordan'), findsOneWidget);

    // Switch to Profile tab and verify registered details.
    await tester.tap(find.text('Profile'));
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

  testWidgets('Lane camera HUD detects simulated left and right lane drift',
      (tester) async {
    await tester.pumpWidget(const LanelessApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Get Started'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Continue as guest'));
    await tester.tap(find.text('Continue as guest'));
    await tester.pumpAndSettle();

    // Open Camera tab and use fixed pump durations while live feed runs.
    await tester.tap(find.text('Camera'));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Lane Camera'), findsOneWidget);
    expect(find.text('SIMULATED FEED'), findsOneWidget);

    // Switch to Drift Left mode and verify warning banner & session log.
    await tester.ensureVisible(find.text('Drift Left'));
    await tester.tap(find.text('Drift Left'));
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('ALERT LEFT'), findsOneWidget);
    expect(find.text('LANE DEPARTURE WARNING'), findsOneWidget);

    // Dismissing the active banner clears it temporarily.
    await tester.ensureVisible(find.text('Dismiss'));
    await tester.tap(find.text('Dismiss'));
    await tester.pump(const Duration(milliseconds: 200));

    // Switch to Drift Right mode and verify right drift warning.
    await tester.ensureVisible(find.text('Drift Right'));
    await tester.tap(find.text('Drift Right'));
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('ALERT RIGHT'), findsOneWidget);
    expect(find.text('LANE DEPARTURE WARNING'), findsOneWidget);

    // Pause detection and verify status updates.
    await tester.ensureVisible(find.text('Pause'));
    await tester.tap(find.text('Pause'));
    await tester.pumpAndSettle();

    expect(find.text('PAUSED'), findsOneWidget);
    expect(find.text('Resume'), findsOneWidget);

    // Returning to Dashboard shows the live drift alert in Recent Alerts.
    await tester.tap(find.text('Dashboard'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Live Lane Monitor'), findsWidgets);
  });

  testWidgets('Safe Gap monitor flags unsafe following distance and voice alert',
      (tester) async {
    await tester.pumpWidget(const LanelessApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Get Started'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Continue as guest'));
    await tester.tap(find.text('Continue as guest'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Gap'));
    await tester.pumpAndSettle();

    expect(find.text('Safe Gap'), findsOneWidget);
    expect(find.text('SAFE GAP'), findsOneWidget);

    await tester.ensureVisible(find.text('Tailgating'));
    await tester.tap(find.text('Tailgating'));
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('UNSAFE GAP'), findsOneWidget);
    expect(find.text('UNSAFE FOLLOWING DISTANCE'), findsOneWidget);
    expect(
      find.textContaining('VOICE ALERT • FOLLOWING DISTANCE'),
      findsOneWidget,
    );

    // Dismissing the voice banner stops active display cleanly.
    await tester.tap(find.byTooltip('Dismiss voice alert'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Dashboard'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Safe Gap Monitor'), findsWidgets);

    // Opening Voice Alerts settings sheet shows controls and preview buttons.
    await tester.tap(find.byTooltip('Voice alerts settings'));
    await tester.pumpAndSettle();
    expect(find.text('Voice Alerts'), findsOneWidget);
    expect(find.text('Lane Drift Warnings'), findsOneWidget);
    expect(find.text('Following Distance Warnings'), findsOneWidget);
    expect(find.text('Test Lane'), findsOneWidget);
    expect(find.text('Test Gap'), findsOneWidget);
  });

  testWidgets('Current Driving Info displays lane status and safety notifications',
      (tester) async {
    await tester.pumpWidget(const LanelessApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Get Started'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Continue as guest'));
    await tester.tap(find.text('Continue as guest'));
    await tester.pumpAndSettle();

    // Open Current Driving Info from the Dashboard summary strip.
    await tester.ensureVisible(find.text('Current Driving Info'));
    await tester.tap(find.text('Current Driving Info'));
    await tester.pumpAndSettle();

    expect(find.text('Driving Info'), findsOneWidget);
    expect(find.text('Lane Status'), findsOneWidget);
    expect(find.text('Safety Notifications'), findsOneWidget);
    expect(find.text('FOLLOWING GAP'), findsOneWidget);
    expect(find.text('All'), findsOneWidget);
    expect(find.text('Lane'), findsOneWidget);
    expect(find.text('Gap'), findsWidgets);
    expect(find.text('Voice'), findsWidgets);
  });

  testWidgets('Lane Discipline Score breakdown updates live on simulated drift',
      (tester) async {
    await tester.pumpWidget(const LanelessApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Get Started'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Continue as guest'));
    await tester.tap(find.text('Continue as guest'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Score breakdown'));
    await tester.tap(find.text('Score breakdown'));
    await tester.pumpAndSettle();

    expect(find.text('Lane Discipline Score'), findsOneWidget);
    expect(find.text('Weighted Breakdown'), findsOneWidget);
    expect(find.text('Lane Centering'), findsOneWidget);
    expect(find.text('Departure Control'), findsOneWidget);
    expect(find.text('Following Distance'), findsOneWidget);
    expect(find.text('Clean-Lane Recovery'), findsOneWidget);
    expect(find.text('Grading Scale'), findsOneWidget);

    await tester.ensureVisible(find.text('-Test Drift'));
    await tester.tap(find.text('-Test Drift'));
    await tester.pumpAndSettle();

    expect(find.text('-6'), findsOneWidget);
  });
}
