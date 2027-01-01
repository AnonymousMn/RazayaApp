import 'dart:async';

import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';
import 'driver_sections.dart';
import 'driver_utils.dart';
import 'operations.dart';
import 'pages/connection_dialog.dart';
import 'pages/pickup_map_page.dart';
import 'pages/registration_page.dart';
import 'transactions_page.dart';

class DriverHome extends StatefulWidget {
  const DriverHome({super.key, this.operations});

  final Operations? operations;

  @override
  State<DriverHome> createState() => _DriverHomeState();
}

class _DriverHomeState extends State<DriverHome> {
  late Operations operations = widget.operations ?? DemoOperations();
  Json? state;
  bool busy = false;
  String? error;
  int page = 0;
  bool demo = true;
  String currency = 'ZAR';
  LatLng? manifestLocation;
  String? manifestLocationError;
  bool loadingManifestLocation = false;
  final Map<String, Json> navigationByPassenger = {};
  final Map<String, String> navigationErrors = {};
  Timer? navigationTimer;
  bool refreshingNavigation = false;
  bool navigationRefreshInProgress = false;

  List<Json> get passengers =>
      (state?['passengers'] as List? ?? []).cast<Json>();
  Json? get trip => state?['trip'] as Json?;
  Map get statuses => trip?['statuses'] as Map? ?? {};
  List<Json> get history => (state?['history'] as List? ?? []).cast<Json>();

  @override
  void initState() {
    super.initState();
    refresh();
  }

  Future<void> refresh() async {
    try {
      final result = await operations.load();
      if (mounted) {
        setState(() {
          state = result;
          error = null;
        });
        _syncNavigationPolling();
      }
    } catch (e) {
      if (mounted) setState(() => error = cleanError(e));
    }
  }

  Future<void> selectPage(int selectedPage) async {
    setState(() => page = selectedPage);
    if (selectedPage == 1 && trip != null) {
      await refreshManifestLocation();
    }
  }

  Future<void> refreshManifestLocation() async {
    if (operations is ApiOperations && trip != null) {
      await refreshNavigation();
      return;
    }
    if (loadingManifestLocation) return;
    setState(() {
      loadingManifestLocation = true;
      manifestLocationError = null;
    });
    try {
      final position = await currentDriverPosition();
      if (mounted) {
        setState(() {
          manifestLocation = LatLng(position.latitude, position.longitude);
          manifestLocationError = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          manifestLocation = null;
          manifestLocationError = cleanError(e);
        });
      }
    } finally {
      if (mounted) setState(() => loadingManifestLocation = false);
    }
  }

  Future<bool> act(String action, [Json data = const {}]) async {
    if (busy) return false;
    setState(() => busy = true);
    try {
      final result = await operations.act(action, data);
      if (mounted) {
        setState(() => state = result);
        _syncNavigationPolling();
        if (trip != null) unawaited(refreshNavigation());
      }
      return true;
    } catch (e) {
      if (mounted) notify(cleanError(e));
      return false;
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void _syncNavigationPolling() {
    final shouldPoll = operations is ApiOperations && trip != null;
    if (shouldPoll && navigationTimer == null) {
      navigationTimer = Timer.periodic(
        const Duration(seconds: 20),
        (_) => unawaited(refreshNavigation()),
      );
      unawaited(refreshNavigation());
    } else if (!shouldPoll && navigationTimer != null) {
      navigationTimer?.cancel();
      navigationTimer = null;
      navigationByPassenger.clear();
      navigationErrors.clear();
      refreshingNavigation = false;
    }
  }

  Future<void> refreshNavigation() async {
    final currentTrip = trip;
    final currentOperations = operations;
    if (currentTrip == null ||
        currentOperations is! ApiOperations ||
        navigationRefreshInProgress) {
      return;
    }
    navigationRefreshInProgress = true;
    if (mounted) {
      setState(() {
        refreshingNavigation = true;
        loadingManifestLocation = true;
        manifestLocationError = null;
      });
    }
    try {
      final tripId = currentTrip['id'].toString();
      try {
        final position = await currentDriverPosition();
        if (mounted) {
          setState(() {
            manifestLocation = LatLng(position.latitude, position.longitude);
          });
        }
        await currentOperations.updateLocation(tripId, {
          'latitude': position.latitude,
          'longitude': position.longitude,
          'accuracy': position.accuracy,
          'speed': position.speed >= 0 ? position.speed : null,
          'heading': position.heading >= 0 ? position.heading : null,
          'recordedAt': position.timestamp.toUtc().toIso8601String(),
        });
        if (mounted) setState(() => manifestLocationError = null);
      } catch (e) {
        if (mounted) {
          setState(() => manifestLocationError = cleanError(e));
        }
      }

      final activePassengerIds = statuses.entries
          .where((entry) => !terminalStatuses.contains(entry.value))
          .map((entry) => entry.key.toString())
          .toList();
      await Future.wait<void>([
        for (final passengerId in activePassengerIds)
          (() async {
            try {
              final result = await currentOperations.navigation(
                tripId,
                passengerId,
              );
              if (!mounted) return;
              setState(() {
                navigationByPassenger[passengerId] = result;
                navigationErrors.remove(passengerId);
              });
            } catch (e) {
              if (!mounted) return;
              setState(() {
                final previous = navigationByPassenger[passengerId];
                if (previous != null) {
                  navigationByPassenger[passengerId] = {
                    ...previous,
                    'available': false,
                    'etaAt': null,
                    'remainingSeconds': null,
                    'progress': null,
                    'unavailableReason': 'Navigation could not be refreshed.',
                  };
                }
                navigationErrors[passengerId] = cleanError(e);
              });
            }
          })(),
      ]);
    } finally {
      navigationRefreshInProgress = false;
      if (mounted) {
        setState(() {
          refreshingNavigation = false;
          loadingManifestLocation = false;
        });
      }
    }
  }

  @override
  void dispose() {
    navigationTimer?.cancel();
    super.dispose();
  }

  void notify(String message) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));

  Future<void> startOrOpenTrip() async {
    if (trip == null && !await act('start')) return;
    if (mounted) await selectPage(1);
  }

  Future<void> completeTrip() async {
    await act('complete');
  }

  Future<void> registerPassenger() async {
    final result = await Navigator.of(context).push<Json>(
      MaterialPageRoute(
        builder: (_) => RegistrationPage(
          currentPassengerCount: _currentPassengerCount,
          vehicleSeats: state?['vehicle_seats'] as int?,
          driverRating: (state?['driver_rating'] as num?)?.toDouble(),
          demoValues: demo,
        ),
      ),
    );
    if (result != null && mounted && await act('register', result)) {
      notify(
        'Passenger request saved as pending. The passenger-app notification is not connected yet.',
      );
    }
  }

  int get _currentPassengerCount =>
      statuses.values.where((status) => status == 'Onboard').length;

  Future<void> setPickupLocation(Json passenger) async {
    final selected = await Navigator.of(context).push<LatLng>(
      MaterialPageRoute(
        builder: (_) =>
            PickupMapPicker(initialPosition: _passengerPosition(passenger)),
      ),
    );
    if (selected == null || !mounted) return;
    await act('pickup_location', {
      'id': passenger['id'].toString(),
      'latitude': selected.latitude,
      'longitude': selected.longitude,
    });
  }

  Future<void> navigateToPickup(Json passenger) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => PickupMapPage(
          operations: operations,
          passenger: passenger,
          demo: demo,
        ),
      ),
    );
    if (mounted) await refresh();
  }

  LatLng? _passengerPosition(Json passenger) {
    final latitude = double.tryParse(
      passenger['pickup_latitude']?.toString() ?? '',
    );
    final longitude = double.tryParse(
      passenger['pickup_longitude']?.toString() ?? '',
    );
    if (latitude == null || longitude == null) return null;
    return LatLng(latitude, longitude);
  }

  Future<void> changeStatus(Json passenger) async {
    final id = passenger['id'].toString();
    final current = statuses[id] as String?;
    final choices = allowedTransitions[current] ?? {};
    final next = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text(passenger['name'].toString()),
              subtitle: Text('Current status: $current'),
            ),
            for (final choice in choices)
              ListTile(
                leading: const Icon(Icons.check_circle_outline),
                title: Text(choice),
                onTap: () => Navigator.pop(context, choice),
              ),
          ],
        ),
      ),
    );
    if (next != null && mounted) {
      await act('status', {'id': id, 'status': next});
    }
  }

  Future<void> connect() async {
    final session = await showDialog<({String url, String token})>(
      context: context,
      builder: (_) => const ConnectionDialog(),
    );
    if (session == null || !mounted) return;
    try {
      final api = ApiOperations(session.url, session.token);
      final result = await api.load();
      if (mounted) {
        setState(() {
          operations = api;
          state = result;
          demo = false;
          page = 0;
          error = null;
        });
        _syncNavigationPolling();
      }
    } catch (e) {
      if (mounted) notify(cleanError(e));
    }
  }

  Future<void> signOut() async {
    final previous = operations;
    setState(() {
      operations = DemoOperations();
      state = null;
      demo = true;
      page = 0;
    });
    _syncNavigationPolling();
    await refresh();
    if (previous is ApiOperations) {
      try {
        await previous.request('/logout', {});
      } catch (_) {
        // The server session expires automatically if it is unreachable.
      }
    }
  }

  Widget _currentSection(Json currentState) => switch (page) {
    0 => DriverDashboardSection(
      state: currentState,
      passengers: passengers,
      demo: demo,
      trip: trip,
      statuses: statuses,
      busy: busy,
      onStartTrip: startOrOpenTrip,
      onRegisterPassenger: registerPassenger,
      onShowPassengers: () => selectPage(4),
    ),
    1 => TripsSection(
      route: currentState['route'].toString(),
      passengers: passengers,
      trip: trip,
      statuses: statuses,
      busy: busy,
      location: manifestLocation,
      locationError: manifestLocationError,
      loadingLocation: loadingManifestLocation,
      onRefreshLocation: refreshManifestLocation,
      onStartTrip: startOrOpenTrip,
      onCompleteTrip: completeTrip,
      onUpdateStatus: changeStatus,
      onSetPickup: setPickupLocation,
      onNavigate: navigateToPickup,
      navigation: navigationByPassenger,
      navigationErrors: navigationErrors,
      refreshingNavigation: refreshingNavigation,
      onRefreshNavigation: () => unawaited(refreshNavigation()),
    ),
    2 => TransactionsPage(
      currency: currency,
      onCurrencyChanged: (value) => setState(() => currency = value),
    ),
    3 => MoreSection(
      onPassengers: () => selectPage(4),
      onHistory: () => selectPage(5),
      onProfile: () => selectPage(6),
    ),
    4 => PassengersSection(
      passengers: passengers,
      busy: busy,
      onRegister: registerPassenger,
      onSetPickup: setPickupLocation,
      onNavigate: navigateToPickup,
    ),
    5 => TripHistorySection(history: history, passengerName: _passengerName),
    6 => DriverProfileSection(state: currentState, onTrip: trip != null),
    _ => const SizedBox.shrink(),
  };

  String _passengerName(String id) =>
      passengers
          .where((passenger) => passenger['id'].toString() == id)
          .map((passenger) => passenger['name'].toString())
          .firstOrNull ??
      id;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.transparent,
    appBar: AppBar(
      title: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.directions_bus_rounded, color: green),
          SizedBox(width: 8),
          Text('MySkoller', style: TextStyle(fontWeight: FontWeight.w800)),
          SizedBox(width: 6),
          Text('Driver', style: TextStyle(color: green, fontSize: 15)),
        ],
      ),
      actions: [
        PopupMenuButton<String>(
          tooltip: 'Account and connection',
          onSelected: (value) {
            if (value == 'connect') {
              connect();
            } else if (value == 'out') {
              signOut();
            } else {
              refresh();
            }
          },
          itemBuilder: (_) => [
            const PopupMenuItem(value: 'refresh', child: Text('Refresh')),
            if (demo)
              const PopupMenuItem(
                value: 'connect',
                child: Text('Connect to server'),
              ),
            if (!demo)
              const PopupMenuItem(value: 'out', child: Text('Sign out')),
          ],
        ),
      ],
    ),
    body: Stack(
      fit: StackFit.expand,
      children: [
        const AppGlassBackground(),
        SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 850),
              child: state == null
                  ? Center(
                      child: error == null
                          ? const CircularProgressIndicator()
                          : Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(error!),
                                TextButton(
                                  onPressed: refresh,
                                  child: const Text('Retry'),
                                ),
                              ],
                            ),
                    )
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                      children: [
                        if (demo)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.science_outlined,
                                  size: 17,
                                  color: muted,
                                ),
                                const SizedBox(width: 6),
                                const Expanded(
                                  child: Text(
                                    'Demo workspace · sample data',
                                    style: TextStyle(
                                      color: muted,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                                TextButton(
                                  onPressed: connect,
                                  child: const Text('Connect'),
                                ),
                              ],
                            ),
                          ),
                        _currentSection(state!),
                      ],
                    ),
            ),
          ),
        ),
      ],
    ),
    bottomNavigationBar: NavigationBar(
      selectedIndex: page > 3 ? 3 : page,
      onDestinationSelected: (selectedPage) =>
          unawaited(selectPage(selectedPage)),
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.dashboard_outlined),
          selectedIcon: Icon(Icons.dashboard_rounded),
          label: 'Home',
        ),
        NavigationDestination(
          icon: Icon(Icons.route_outlined),
          selectedIcon: Icon(Icons.route_rounded),
          label: 'Trips',
        ),
        NavigationDestination(
          icon: Icon(Icons.swap_horiz_outlined),
          selectedIcon: Icon(Icons.swap_horiz_rounded),
          label: 'Transact',
        ),
        NavigationDestination(
          icon: Icon(Icons.more_horiz),
          selectedIcon: Icon(Icons.more_horiz_rounded),
          label: 'More',
        ),
      ],
    ),
  );
}
