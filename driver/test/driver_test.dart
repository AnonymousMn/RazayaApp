import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:myskoller_driver/driver_sections.dart';
import 'package:myskoller_driver/driver_utils.dart';
import 'package:myskoller_driver/main.dart';
import 'package:myskoller_driver/operations.dart';
import 'package:myskoller_driver/pages/connection_dialog.dart';
import 'package:myskoller_driver/passenger_mini_map.dart';

void main() {
  testWidgets('sign-in dialog offers Google and Apple placeholders', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showDialog<void>(
                context: context,
                builder: (_) => const ConnectionDialog(),
              ),
              child: const Text('Open sign-in'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open sign-in'));
    await tester.pumpAndSettle();
    expect(find.text('Continue with Google'), findsOneWidget);
    expect(find.text('Continue with Apple'), findsOneWidget);

    await tester.tap(find.text('Continue with Google'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Google sign-in is not configured'),
      findsOneWidget,
    );
  });

  test('trip lifecycle enforces transitions and retains history', () async {
    final ops = DemoOperations();
    var state = await ops.act('start', {});
    expect((state['trip']['statuses'] as Map).length, 3);
    await expectLater(ops.act('complete', {}), throwsException);
    await expectLater(
      ops.act('status', {'id': '4', 'status': 'Absent'}),
      throwsA(anything),
    );
    await ops.act('status', {'id': '1', 'status': 'Collected'});
    await ops.act('status', {'id': '1', 'status': 'Onboard'});
    await ops.act('status', {'id': '1', 'status': 'Dropped off'});
    await ops.act('status', {'id': '2', 'status': 'Absent'});
    await ops.act('status', {'id': '3', 'status': 'Cancelled'});
    state = await ops.act('complete', {});
    expect(state['trip'], isNull);
    expect(state['history'], hasLength(1));
    expect(state['history'][0]['events'], hasLength(5));
  });

  test(
    'registration stays pending and is excluded from the manifest',
    () async {
      final ops = DemoOperations();
      final state = await ops.act('register', {
        'name': 'Test Passenger',
        'pickup': 'Home',
        'destination': 'School',
        'guardian': 'Parent',
        'phone': '0821234567',
      });
      expect(state['passengers'].last['account'], 'Pending');
      final started = await ops.act('start', {});
      expect(started['trip']['statuses'], hasLength(3));
    },
  );

  test('demo mode does not invent a driving ETA', () async {
    final ops = DemoOperations();
    final state = await ops.act('register', {
      'name': 'Pickup test',
      'pickup': 'Home',
      'pickup_latitude': -25.75,
      'pickup_longitude': 28.2,
      'destination': 'School',
      'guardian': 'Parent',
      'phone': '0821234567',
      'request_context': {'current_passenger_count': 1},
    });
    final passenger = state['passengers'].last;
    await expectLater(
      ops.act('eta', {
        'id': passenger['id'],
        'latitude': -25.74,
        'longitude': 28.21,
      }),
      throwsA(
        isA<Exception>().having(
          (error) => error.toString(),
          'message',
          contains('unavailable in demo mode'),
        ),
      ),
    );
  });

  test(
    'manifest pickups sort nearest first and leave unknown locations last',
    () {
      final passengers = <Json>[
        {'id': 'far', 'pickup_latitude': 1.0, 'pickup_longitude': 1.0},
        {'id': 'unknown'},
        {'id': 'near', 'pickup_latitude': 0.1, 'pickup_longitude': 0.1},
      ];

      final sorted = sortPassengersByProximity(passengers, const LatLng(0, 0));

      expect(sorted.map((p) => p['id']), ['near', 'far', 'unknown']);
      expect(sortPassengersByProximity(passengers, null).map((p) => p['id']), [
        'far',
        'unknown',
        'near',
      ]);
    },
  );

  testWidgets('dashboard opens manifest and updates a passenger', (
    tester,
  ) async {
    await tester.pumpWidget(const DriverApp());
    await tester.pumpAndSettle();
    expect(find.text('Driver dashboard'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Start trip'), 300);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start trip'));
    await tester.pumpAndSettle();
    expect(find.text('Trips'), findsWidgets);
    await tester.scrollUntilVisible(find.text('Update status').first, 300);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Update status').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Collected'));
    await tester.pumpAndSettle();
    expect(find.text('Collected'), findsOneWidget);
  });

  testWidgets('mini-map shows active passengers with valid coordinates', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PassengerMiniMap(
            demo: false,
            passengers: [
              {
                'id': 'mapped',
                'name': 'Mapped passenger',
                'pickup': 'Home',
                'account': 'Active',
                'pickup_latitude': -25.5,
                'pickup_longitude': 28.1,
              },
              {
                'id': 'unmapped',
                'name': 'Unmapped passenger',
                'account': 'Active',
                'pickup_latitude': 'invalid',
                'pickup_longitude': 28.1,
              },
              {
                'id': 'pending',
                'name': 'Pending passenger',
                'account': 'Pending',
                'pickup_latitude': -25.6,
                'pickup_longitude': 28.2,
              },
            ],
          ),
        ),
      ),
    );

    expect(find.text('PASSENGER PICKUPS · 1'), findsOneWidget);
  });

  testWidgets('trip navigation clearly marks stale location as unavailable', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: NavigationPanel(
            passenger: {'id': '7', 'pickup': 'Home'},
            navigation: {
              'phase': 'pickup',
              'targetStop': 'Home',
              'available': false,
              'unavailableReason': 'Driver location is stale',
              'motionState': -1,
              'lastLocationAt': '2027-01-01T10:06:00Z',
            },
            error: null,
            loading: false,
            location: null,
            onRefresh: () {},
          ),
        ),
      ),
    );

    expect(find.text('Home'), findsOneWidget);
    expect(find.text('ETA unavailable'), findsOneWidget);
    expect(find.textContaining('Driver location is stale'), findsOneWidget);
    expect(find.text('Vehicle · Offline'), findsOneWidget);
    expect(find.textContaining('Last update ·'), findsOneWidget);
  });

  testWidgets('registration validates required fields', (tester) async {
    await tester.pumpWidget(const DriverApp());
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('More'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Passengers'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Register passenger'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).last, const Offset(0, -600));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Submit registration'));
    await tester.tap(find.text('Submit registration'));
    await tester.pumpAndSettle();
    expect(find.text('Required'), findsWidgets);
  });

  testWidgets('profile shows driver and car information', (tester) async {
    await tester.pumpWidget(const DriverApp());
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('More'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Profile'), findsOneWidget);
    expect(find.text('Driver information'), findsOneWidget);
    expect(find.text('Car information'), findsOneWidget);
    expect(find.text('Toyota Quantum · GP 482 731'), findsOneWidget);
  });

  testWidgets(
    'navigation opens Transact with currency and withdrawal history',
    (tester) async {
      await tester.pumpWidget(const DriverApp());
      await tester.pumpAndSettle();
      expect(find.text('Trips'), findsOneWidget);
      await tester.tap(find.text('Transact'));
      await tester.pumpAndSettle();
      expect(find.text('Transactions'), findsOneWidget);
      expect(find.text('Withdrawals'), findsOneWidget);
      expect(find.text('No transactions yet.'), findsOneWidget);
      expect(find.text('No withdrawal history yet.'), findsOneWidget);

      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('USD · US dollar').last);
      await tester.pumpAndSettle();
      expect(find.text('USD · US dollar'), findsOneWidget);
    },
  );
}
