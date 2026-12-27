import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:flutter_application_1/main.dart';

void main() {
  testWidgets('shows ride details and confirms pickup by sliding right', (
    tester,
  ) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text('Good Morning,'), findsOneWidget);
    expect(find.text('Thami!'), findsOneWidget);
    expect(find.text('Soshanguve').first, findsOneWidget);
    expect(find.text('Pretoria Boys').first, findsOneWidget);
    expect(find.text('Driver: David Makhubela'), findsOneWidget);

    final slider = find.byKey(const ValueKey('ride-confirm-slider'));
    await tester.drag(slider, Offset(tester.getSize(slider).width, 0));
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
    await tester.pumpWidget(const MyApp());

    final slider = find.byKey(const ValueKey('ride-confirm-slider'));
    await tester.drag(slider, Offset(-tester.getSize(slider).width, 0));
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
    await tester.pumpWidget(const MyApp());

    expect(find.text('4.2 km to finish'), findsOneWidget);
    expect(find.text('18 min'), findsOneWidget);
    expect(find.text('ETA 6:30 AM'), findsOneWidget);
    expect(find.byIcon(Icons.directions_car_filled_rounded), findsOneWidget);
    expect(find.byIcon(Icons.flag_rounded), findsOneWidget);
  });

  testWidgets('edits the route', (tester) async {
    await tester.pumpWidget(const MyApp());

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
    await tester.pumpAndSettle();

    expect(find.text('Hatfield').first, findsOneWidget);
    expect(find.text('School').first, findsOneWidget);
  });

  testWidgets('opens driver messaging and sends a text message', (
    tester,
  ) async {
    await tester.pumpWidget(const MyApp());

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
    await tester.pumpAndSettle();

    expect(find.text('I will be outside.'), findsOneWidget);
  });

  testWidgets('shows photo options and a call action in messaging', (
    tester,
  ) async {
    await tester.pumpWidget(const MyApp());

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
    await tester.pumpWidget(const MyApp());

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
    await tester.pumpAndSettle();

    expect(find.text('Profile complete'), findsOneWidget);
    expect(find.text('Thami!'), findsOneWidget);
  });
}
