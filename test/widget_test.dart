import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:flutter_application_1/main.dart';

Future<void> _pumpApp(WidgetTester tester) async {
  await tester.pumpWidget(const MyApp());
  await tester.pump(const Duration(milliseconds: 800));
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.text('Explore the app preview'));
  await tester.tap(find.text('Explore the app preview'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('shows a temporary preview loading screen on startup', (
    tester,
  ) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text('Getting your ride ready'), findsOneWidget);
    expect(
      find.text('Preview mode · server sync is not configured'),
      findsOneWidget,
    );

    await tester.pump(const Duration(milliseconds: 800));
    await tester.pumpAndSettle();

    expect(find.text('Welcome to MySkoller'), findsOneWidget);
    expect(find.text('Sign up with Google / Gmail'), findsOneWidget);
    expect(find.text('Sign up with Apple ID'), findsOneWidget);

    await tester.ensureVisible(find.text('Explore the app preview'));
    await tester.tap(find.text('Explore the app preview'));
    await tester.pumpAndSettle();

    expect(find.text('Good Morning,'), findsOneWidget);
    expect(find.text('Preview mode · changes are not synced'), findsOneWidget);
  });

  testWidgets(
    'previews email, Google, and Apple registration without claiming success',
    (tester) async {
      await tester.pumpWidget(const MyApp());
      await tester.pump(const Duration(milliseconds: 800));
      await tester.pumpAndSettle();

      final submit = find.byKey(const ValueKey('login-email-submit'));
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.pumpAndSettle();
      expect(find.text('Enter a valid email address.'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextField, 'Email address'),
        'thami@example.com',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Password'),
        'securepass123',
      );
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.pump();
      expect(find.text('Creating preview account…'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 800));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Preview only: email registration is not connected to an auth provider.',
        ),
        findsOneWidget,
      );

      final googleButton = find.byKey(const ValueKey('login-google'));
      await tester.ensureVisible(googleButton);
      await tester.tap(googleButton);
      await tester.pump();
      expect(find.text('Connecting…'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 800));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Preview only: Google registration is not connected to an auth provider.',
        ),
        findsOneWidget,
      );

      expect(find.byKey(const ValueKey('login-apple')), findsOneWidget);
    },
  );

  testWidgets('morphs the selected navigation pill between sections', (
    tester,
  ) async {
    await _pumpApp(tester);

    await tester.tap(find.byKey(const ValueKey('navigation-schedule')));
    await tester.pumpAndSettle();
    expect(find.text('Your school rides'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('navigation-fare')));
    await tester.pumpAndSettle();
    expect(find.text('Fare balance'), findsOneWidget);
  });

  testWidgets('profile settings slides away without leaving the home screen', (
    tester,
  ) async {
    await _pumpApp(tester);

    await tester.tap(find.byTooltip('Complete profile'));
    await tester.pumpAndSettle();
    expect(find.text('Profile settings'), findsOneWidget);

    await tester.tap(find.byTooltip('Close profile settings'));
    await tester.pumpAndSettle();
    expect(find.text('Good Morning,'), findsOneWidget);
    expect(find.text('Profile settings'), findsNothing);
  });

  testWidgets('confirms logout before returning to the sign-in preview', (
    tester,
  ) async {
    await _pumpApp(tester);

    await tester.tap(find.byTooltip('Complete profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Log out'));
    await tester.pumpAndSettle();

    expect(find.text('Log out?'), findsOneWidget);
    expect(
      find.text(
        'Return to the sign-in preview? No server session is connected.',
      ),
      findsOneWidget,
    );

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Profile settings'), findsOneWidget);

    await tester.tap(find.byTooltip('Log out'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Log out'));
    await tester.pumpAndSettle();

    expect(find.text('Welcome to MySkoller'), findsOneWidget);
    expect(find.text('Sign up with Google / Gmail'), findsOneWidget);
  });

  testWidgets('shows ride details and confirms pickup by sliding right', (
    tester,
  ) async {
    await _pumpApp(tester);

    expect(find.text('Good Morning,'), findsOneWidget);
    expect(find.text('Thami!'), findsOneWidget);
    expect(find.text('Soshanguve').first, findsOneWidget);
    expect(find.text('Pretoria Boys').first, findsOneWidget);
    expect(find.text('Driver: David Makhubela'), findsOneWidget);

    final slider = find.byKey(const ValueKey('ride-confirm-slider'));
    await tester.ensureVisible(slider);
    await tester.drag(slider, Offset(tester.getSize(slider).width, 0));
    await tester.pump();
    expect(find.text('Updating ride preview…'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 800));
    await tester.pumpAndSettle();

    expect(find.text('Pickup Confirmed'), findsOneWidget);
    expect(slider, findsNothing);

    final confirmation = find.byKey(const ValueKey('ride-confirmation-status'));
    await tester.ensureVisible(confirmation);
    await tester.tap(confirmation);
    await tester.pumpAndSettle();

    expect(find.text('Awaiting confirmation'), findsOneWidget);
    expect(slider, findsOneWidget);
  });

  testWidgets('skips the ride by sliding left', (tester) async {
    await _pumpApp(tester);

    final slider = find.byKey(const ValueKey('ride-confirm-slider'));
    await tester.ensureVisible(slider);
    await tester.drag(slider, Offset(-tester.getSize(slider).width, 0));
    await tester.pump();
    expect(find.text('Updating ride preview…'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 800));
    await tester.pumpAndSettle();

    expect(find.text('Ride Skipped'), findsOneWidget);
    expect(slider, findsNothing);

    final confirmation = find.byKey(const ValueKey('ride-confirmation-status'));
    await tester.ensureVisible(confirmation);
    await tester.tap(confirmation);
    await tester.pumpAndSettle();

    expect(find.text('Awaiting confirmation'), findsOneWidget);
    expect(slider, findsOneWidget);
  });

  testWidgets('shows car progress, remaining distance, and arrival estimate', (
    tester,
  ) async {
    await _pumpApp(tester);

    expect(find.text('4.2 km to finish'), findsOneWidget);
    expect(find.text('18 min'), findsOneWidget);
    expect(find.text('ETA 6:30 AM'), findsOneWidget);
    expect(find.byIcon(Icons.directions_car_filled_rounded), findsOneWidget);
    expect(find.byIcon(Icons.flag_rounded), findsOneWidget);
  });

  testWidgets('edits the route', (tester) async {
    await _pumpApp(tester);

    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextField, 'Soshanguve'),
      'Hatfield',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Pretoria Boys'),
      'School',
    );
    await tester.tap(find.text('Save'));
    await tester.pump();
    expect(find.text('Saving preview…'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 800));
    await tester.pumpAndSettle();

    expect(find.text('Hatfield').first, findsOneWidget);
    expect(find.text('School').first, findsOneWidget);
  });

  testWidgets('opens driver messaging and sends a text message', (
    tester,
  ) async {
    await _pumpApp(tester);

    final messageButton = find.text('Message Driver');
    await tester.ensureVisible(messageButton);
    await tester.tap(messageButton);
    await tester.pumpAndSettle();

    expect(find.text('David Makhubela'), findsOneWidget);
    expect(
      find.text('Hi Thami, I’m on my way. I’ll be there by 6:30 AM.'),
      findsOneWidget,
    );

    await tester.enterText(find.byType(TextField), 'I will be outside.');
    await tester.tap(find.byTooltip('Send message'));
    await tester.pump();
    expect(find.text('Sending…'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 800));
    await tester.pumpAndSettle();

    expect(find.text('I will be outside.'), findsOneWidget);
    expect(
      find.text('Message added to preview only; it was not sent.'),
      findsOneWidget,
    );
  });

  testWidgets('shows photo options and a call action in messaging', (
    tester,
  ) async {
    await _pumpApp(tester);

    final messageButton = find.text('Message Driver');
    await tester.ensureVisible(messageButton);
    await tester.tap(messageButton);
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Add a photo'));
    await tester.pumpAndSettle();
    expect(find.text('Take a photo'), findsOneWidget);
    expect(find.text('Choose from gallery'), findsOneWidget);
    await tester.tap(find.text('Take a photo'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Call driver'));
    await tester.pumpAndSettle();
    expect(find.text('Calling David Makhubela…'), findsOneWidget);
  });

  testWidgets('marks the profile incomplete until required details are saved', (
    tester,
  ) async {
    await _pumpApp(tester);

    expect(find.textContaining('Profile incomplete'), findsOneWidget);
    await tester.tap(find.byTooltip('Complete profile'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextField, 'Full name'),
      'Thami Mokoena',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Home address'),
      '12 Green Street, Pretoria',
    );
    final saveButton = find.text('Save profile');
    await tester.ensureVisible(saveButton);
    await tester.tap(saveButton);
    await tester.pumpAndSettle();
    expect(find.text('Enter a valid phone number.'), findsOneWidget);

    final phoneField = find.widgetWithText(TextField, 'Phone number');
    await tester.ensureVisible(phoneField);
    await tester.enterText(phoneField, '+27123456789');
    final emailField = find.widgetWithText(TextField, 'Email address');
    await tester.ensureVisible(emailField);
    await tester.enterText(emailField, 'thami@example.com');
    await tester.ensureVisible(saveButton);
    await tester.tap(saveButton);
    await tester.pump();
    expect(find.text('Saving preview…'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 800));
    await tester.pumpAndSettle();

    expect(find.text('Profile complete'), findsNothing);
    expect(find.textContaining('Profile incomplete'), findsNothing);
    expect(find.byTooltip('Edit profile'), findsOneWidget);
    expect(find.text('Thami!'), findsOneWidget);
  });

  testWidgets('shows a loading state instead of claiming payment succeeded', (
    tester,
  ) async {
    await _pumpApp(tester);

    await tester.tap(find.byKey(const ValueKey('navigation-fare')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pay balance'));
    await tester.pump();

    expect(find.text('Preparing preview…'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 800));
    await tester.pumpAndSettle();

    expect(
      find.text('Payment preview only; no payment or server sync was made.'),
      findsOneWidget,
    );
  });
}
