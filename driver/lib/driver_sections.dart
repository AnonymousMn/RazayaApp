import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';
import 'driver_utils.dart';
import 'osm_map.dart';
import 'operations.dart';
import 'passenger_mini_map.dart';

class DriverDashboardSection extends StatelessWidget {
  const DriverDashboardSection({
    super.key,
    required this.state,
    required this.passengers,
    required this.demo,
    required this.trip,
    required this.statuses,
    required this.busy,
    required this.onStartTrip,
    required this.onRegisterPassenger,
    required this.onShowPassengers,
  });

  final Json state;
  final List<Json> passengers;
  final bool demo;
  final Json? trip;
  final Map statuses;
  final bool busy;
  final VoidCallback onStartTrip;
  final VoidCallback onRegisterPassenger;
  final VoidCallback onShowPassengers;

  @override
  Widget build(BuildContext context) {
    final active = passengers.where((p) => p['account'] == 'Active').length;
    final pending = passengers.length - active;
    final resolved = statuses.values.where(terminalStatuses.contains).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Driver dashboard',
          style: Theme.of(context).textTheme.headlineMedium
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 4),
        Text(
          '${dateLabel(DateTime.now())} · ${state['driver']}',
          style: const TextStyle(color: muted),
        ),
        const SizedBox(height: 16),
        PassengerMiniMap(passengers: passengers, demo: demo),
        const SizedBox(height: 22),
        ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Container(
            padding: const EdgeInsets.all(22),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [dark, green],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Stack(
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: FractalMazePainter(
                      color: Colors.white.withValues(alpha: 0.1),
                      strokeWidth: 1.2,
                    ),
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.route, color: Colors.white70),
                        const SizedBox(width: 8),
                        Text(
                          trip == null ? 'Assigned route' : 'Trip in progress',
                          style: const TextStyle(color: Colors.white70),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      state['route'].toString(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(
                          Icons.directions_car_outlined,
                          color: Colors.white70,
                          size: 19,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            state['vehicle'].toString(),
                            style: const TextStyle(color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: dark,
                      ),
                      onPressed: busy || (trip == null && active == 0)
                          ? null
                          : onStartTrip,
                      icon: Icon(
                        trip == null
                            ? Icons.play_arrow
                            : Icons.assignment_outlined,
                      ),
                      label: Text(trip == null ? 'Start trip' : 'Open trips'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 22),
        Text(
          'Today’s overview',
          style: Theme.of(context).textTheme.titleLarge
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: _Stat('$active', 'Active', Icons.people_outline)),
            const SizedBox(width: 8),
            Expanded(
              child: _Stat('$pending', 'Pending', Icons.pending_outlined),
            ),
            const SizedBox(width: 8),
            Expanded(child: _Stat('$resolved', 'Resolved', Icons.task_alt)),
          ],
        ),
        const SizedBox(height: 22),
        if (trip != null) ...[
          Text(
            'Trip progress · $resolved / ${statuses.length}',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: statuses.isEmpty ? 0 : resolved / statuses.length,
          ),
          const SizedBox(height: 20),
        ],
        OutlinedButton.icon(
          onPressed: onRegisterPassenger,
          icon: const Icon(Icons.person_add_alt_1),
          label: const Text('Register passenger'),
        ),
        const SizedBox(height: 12),
        GlassSurface(
          child: Material(
            type: MaterialType.transparency,
            child: ListTile(
              leading: const Icon(Icons.people_outline, color: green),
              title: const Text('Assigned passengers'),
              subtitle: const Text('Review account and pickup details'),
              trailing: const Icon(Icons.chevron_right),
              onTap: onShowPassengers,
            ),
          ),
        ),
      ],
    );
  }
}

class NavigationPanel extends StatelessWidget {
  const NavigationPanel({
    super.key,
    required this.passenger,
    required this.navigation,
    required this.error,
    required this.loading,
    required this.location,
    required this.onRefresh,
  });

  final Json? passenger;
  final Json? navigation;
  final String? error;
  final bool loading;
  final LatLng? location;
  final VoidCallback onRefresh;

  String _motionLabel(Object? value) => switch (value) {
    1 => 'Moving',
    0 => 'Stopped',
    _ => 'Offline',
  };

  String _timeLabel(Object? value) {
    final time = DateTime.tryParse(value?.toString() ?? '');
    if (time == null) return 'No location update yet';
    final local = time.toLocal();
    final hour = local.hour % 12 == 0 ? 12 : local.hour % 12;
    final minute = local.minute.toString().padLeft(2, '0');
    final period = local.hour < 12 ? 'AM' : 'PM';
    return 'Last update · $hour:$minute $period';
  }

  String _etaLabel(Json value) {
    final seconds = value['remainingSeconds'] as int? ?? 0;
    final remaining = seconds < 60
        ? 'Less than 1 min'
        : () {
            final minutes = (seconds / 60).ceil();
            final hours = minutes ~/ 60;
            final left = minutes % 60;
            if (hours == 0) return '$minutes min';
            return left == 0 ? '$hours hr' : '$hours hr $left min';
          }();
    final eta = DateTime.tryParse(value['etaAt']?.toString() ?? '');
    if (eta == null) return remaining;
    final local = eta.toLocal();
    final hour = local.hour % 12 == 0 ? 12 : local.hour % 12;
    final minute = local.minute.toString().padLeft(2, '0');
    final period = local.hour < 12 ? 'AM' : 'PM';
    return '$remaining · ETA $hour:$minute $period';
  }

  @override
  Widget build(BuildContext context) {
    final value = navigation;
    final coordinates = value?['targetCoordinates'] as Map?;
    final target = coordinates == null
        ? null
        : LatLng(
            (coordinates['latitude'] as num).toDouble(),
            (coordinates['longitude'] as num).toDouble(),
          );
    final canShowMap =
        location != null && target != null && value?['motionState'] != -1;
    final points = [
      for (final point in (value?['routePoints'] as List? ?? []))
        if (point is List && point.length == 2)
          LatLng((point[0] as num).toDouble(), (point[1] as num).toDouble()),
    ];
    final available = value?['available'] == true;
    final progress = (value?['progress'] as num?)?.toDouble();
    final motion = value?['motionState'];

    return GlassSurface(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.navigation_rounded, color: green),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Live trip navigation',
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
              IconButton(
                tooltip: 'Refresh navigation',
                onPressed: loading ? null : onRefresh,
                icon: Icon(loading ? Icons.hourglass_top : Icons.refresh),
              ),
            ],
          ),
          if (canShowMap)
            ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: SizedBox(
                height: 190,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    OsmMap(
                      initialCenter: mapCenterFor([
                        location!,
                        ...points,
                        target,
                      ], location!),
                      initialZoom: mapZoomFor([
                        location!,
                        ...points,
                        target,
                      ], fallback: 13),
                      markers: [
                        OsmMapMarker(
                          point: location!,
                          child: const Icon(
                            Icons.directions_bus,
                            color: dark,
                            size: 34,
                          ),
                        ),
                        OsmMapMarker(
                          point: target,
                          child: const Icon(
                            Icons.location_pin,
                            color: Color(0xff2878c8),
                            size: 42,
                          ),
                        ),
                      ],
                      routePoints: points,
                    ),
                    Positioned(
                      left: 10,
                      top: 10,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.94),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          child: Text(
                            points.length > 1
                                ? 'LIVE LOCATION · ROUTE'
                                : 'LIVE LOCATION · ROUTE UNAVAILABLE',
                            style: const TextStyle(
                              color: dark,
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.4,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            Container(
              height: 112,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: const Color(0xfff4f0e5),
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Text(
                'Live map appears when your location and target stop are available.',
                textAlign: TextAlign.center,
                style: TextStyle(color: muted),
              ),
            ),
          const SizedBox(height: 12),
          if (passenger == null)
            const Text(
              'No passenger has an active navigation leg.',
              style: TextStyle(color: muted),
            )
          else ...[
            Text(
              value?['phase'] == 'destination' ? 'Destination' : 'Next pickup',
              style: const TextStyle(color: muted, fontSize: 12),
            ),
            Text(
              value?['targetStop']?.toString() ??
                  passenger!['pickup']?.toString() ??
                  'Target stop unavailable',
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Text(
              available ? _etaLabel(value!) : 'ETA unavailable',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: available ? green : muted,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (available && progress != null) ...[
              const SizedBox(height: 6),
              LinearProgressIndicator(
                value: progress.clamp(0, 1).toDouble(),
                minHeight: 6,
                borderRadius: BorderRadius.circular(8),
              ),
              const SizedBox(height: 3),
              Text(
                'Current leg · ${(progress * 100).round()}%',
                style: const TextStyle(color: muted, fontSize: 11),
              ),
            ],
            if (!available)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  value?['unavailableReason']?.toString() ??
                      error ??
                      (loading
                          ? 'Loading the latest location and route data.'
                          : 'Waiting for reliable location and routing data.'),
                  style: const TextStyle(color: muted, fontSize: 12),
                ),
              ),
            if (error != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  'Refresh failed: $error',
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 12,
              runSpacing: 4,
              children: [
                _NavigationTag(
                  icon: Icons.directions_bus_outlined,
                  text: 'Vehicle · ${_motionLabel(motion)}',
                ),
                _NavigationTag(
                  icon: Icons.schedule_outlined,
                  text: _timeLabel(value?['lastLocationAt']),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _NavigationTag extends StatelessWidget {
  const _NavigationTag({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 15, color: muted),
      const SizedBox(width: 4),
      Text(text, style: const TextStyle(color: muted, fontSize: 11)),
    ],
  );
}

class _PassengerNavigationDetails extends StatelessWidget {
  const _PassengerNavigationDetails({
    required this.navigation,
    required this.error,
  });
  final Json? navigation;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final value = navigation;
    final available = value?['available'] == true;
    final seconds = value?['remainingSeconds'] as int?;
    final progress = (value?['progress'] as num?)?.toDouble();
    final phase = value?['phase'] == 'destination' ? 'Destination' : 'Pickup';
    final eta = seconds == null
        ? 'ETA unavailable'
        : seconds < 60
        ? '<1 min'
        : '${(seconds / 60).ceil()} min';
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$phase target · ${value?['targetStop'] ?? 'Waiting for navigation data'}',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          Text(
            available
                ? '$eta · ${progress == null ? 0 : (progress * 100).round()}% leg progress'
                : value?['unavailableReason']?.toString() ??
                      error ??
                      'ETA unavailable until location and route data are ready',
            style: const TextStyle(color: muted, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class TripsSection extends StatelessWidget {
  const TripsSection({
    super.key,
    required this.route,
    required this.passengers,
    required this.trip,
    required this.statuses,
    required this.busy,
    required this.location,
    required this.locationError,
    required this.loadingLocation,
    required this.onRefreshLocation,
    required this.onStartTrip,
    required this.onCompleteTrip,
    required this.onUpdateStatus,
    required this.onSetPickup,
    required this.onNavigate,
    required this.navigation,
    required this.navigationErrors,
    required this.refreshingNavigation,
    required this.onRefreshNavigation,
  });

  final String route;
  final List<Json> passengers;
  final Json? trip;
  final Map statuses;
  final bool busy;
  final LatLng? location;
  final String? locationError;
  final bool loadingLocation;
  final VoidCallback onRefreshLocation;
  final VoidCallback onStartTrip;
  final VoidCallback onCompleteTrip;
  final ValueChanged<Json> onUpdateStatus;
  final ValueChanged<Json> onSetPickup;
  final ValueChanged<Json> onNavigate;
  final Map<String, Json> navigation;
  final Map<String, String> navigationErrors;
  final bool refreshingNavigation;
  final VoidCallback onRefreshNavigation;

  @override
  Widget build(BuildContext context) {
    final allResolved = statuses.values.every(terminalStatuses.contains);
    final assigned = passengers
        .where((p) => statuses.containsKey(p['id'].toString()))
        .toList();
    final orderedAssigned = sortPassengersByProximity(assigned, location);
    final currentPassenger = orderedAssigned.where((passenger) {
      return !terminalStatuses.contains(statuses[passenger['id'].toString()]);
    }).firstOrNull;
    final currentPassengerId = currentPassenger?['id'].toString();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SectionHeading(title: 'Trips', subtitle: route),
        if (trip != null) ...[
          NavigationPanel(
            passenger: currentPassenger,
            navigation: currentPassengerId == null
                ? null
                : navigation[currentPassengerId],
            error: currentPassengerId == null
                ? null
                : navigationErrors[currentPassengerId] ?? locationError,
            loading: refreshingNavigation,
            location: location,
            onRefresh: onRefreshNavigation,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  location == null ? 'Pickup order' : 'Nearest pickup first',
                  style: const TextStyle(
                    color: muted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: loadingLocation ? null : onRefreshLocation,
                icon: Icon(
                  loadingLocation ? Icons.hourglass_top : Icons.my_location,
                ),
                label: Text(loadingLocation ? 'Locating…' : 'Update location'),
              ),
            ],
          ),
          if (locationError != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                'Could not refresh driver location: $locationError. '
                'Showing pickups in their original order.',
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          if (location != null)
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Text(
                'Distances are approximate, straight-line distances.',
                style: TextStyle(color: muted, fontSize: 12),
              ),
            ),
        ],
        if (trip == null)
          FilledButton.icon(
            onPressed: busy ? null : onStartTrip,
            icon: const Icon(Icons.play_arrow),
            label: const Text('Start trip'),
          )
        else ...[
          for (final passenger in orderedAssigned)
            PassengerCard(
              passenger: passenger,
              status: statuses[passenger['id'].toString()].toString(),
              editable: true,
              distanceFromDriver: location == null
                  ? null
                  : pickupDistanceMeters(passenger, location!),
              onUpdateStatus: () => onUpdateStatus(passenger),
              onSetPickup: () => onSetPickup(passenger),
              onNavigate: () => onNavigate(passenger),
              navigation: navigation[passenger['id'].toString()],
              navigationError: navigationErrors[passenger['id'].toString()],
            ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: busy || !allResolved ? null : onCompleteTrip,
            icon: const Icon(Icons.flag_outlined),
            label: const Text('Complete trip'),
          ),
          if (!allResolved)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text(
                'Resolve all passenger statuses to complete the trip.',
                style: TextStyle(color: muted),
              ),
            ),
        ],
        if (trip == null)
          const Padding(
            padding: EdgeInsets.only(top: 12),
            child: Text(
              'Start a trip to record collections, absences and drop-offs.',
            ),
          ),
      ],
    );
  }
}

class PassengersSection extends StatelessWidget {
  const PassengersSection({
    super.key,
    required this.passengers,
    required this.busy,
    required this.onRegister,
    required this.onSetPickup,
    required this.onNavigate,
  });

  final List<Json> passengers;
  final bool busy;
  final VoidCallback onRegister;
  final ValueChanged<Json> onSetPickup;
  final ValueChanged<Json> onNavigate;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const _SectionHeading(
        title: 'Passengers',
        subtitle: 'Accounts assigned to your route',
      ),
      OutlinedButton.icon(
        onPressed: busy ? null : onRegister,
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text('Register passenger'),
      ),
      const SizedBox(height: 12),
      for (final passenger in passengers)
        PassengerCard(
          passenger: passenger,
          status: passenger['account'].toString(),
          onSetPickup: () => onSetPickup(passenger),
          onNavigate: () => onNavigate(passenger),
        ),
      if (passengers.isEmpty) const Text('No passengers assigned.'),
    ],
  );
}

class PassengerCard extends StatelessWidget {
  const PassengerCard({
    super.key,
    required this.passenger,
    required this.status,
    this.editable = false,
    this.distanceFromDriver,
    this.onUpdateStatus,
    this.onSetPickup,
    this.onNavigate,
    this.navigation,
    this.navigationError,
  });

  final Json passenger;
  final String status;
  final bool editable;
  final double? distanceFromDriver;
  final VoidCallback? onUpdateStatus;
  final VoidCallback? onSetPickup;
  final VoidCallback? onNavigate;
  final Json? navigation;
  final String? navigationError;

  @override
  Widget build(BuildContext context) {
    final name = passenger['name'].toString();
    return GlassSurface(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: const Color(0xffdcefdc),
                child: Text(
                  name.isEmpty ? '?' : name.substring(0, 1).toUpperCase(),
                  style: const TextStyle(
                    color: dark,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  name,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Chip(
                label: Text(status, style: const TextStyle(fontSize: 11)),
                backgroundColor: status == 'Pending'
                    ? const Color(0xffffe7bb)
                    : const Color(0xffe0efdf),
                side: BorderSide.none,
              ),
            ],
          ),
          const SizedBox(height: 10),
          _DetailLine(
            icon: Icons.location_on_outlined,
            text: 'Pickup · ${passenger['pickup']}',
          ),
          if (distanceFromDriver != null)
            _DetailLine(
              icon: Icons.near_me_outlined,
              text:
                  '${(distanceFromDriver! / 1000).toStringAsFixed(1)} km from you',
            ),
          _DetailLine(
            icon: Icons.school_outlined,
            text: 'Destination · ${passenger['destination']}',
          ),
          if (editable && (navigation != null || navigationError != null))
            _PassengerNavigationDetails(
              navigation: navigation,
              error: navigationError,
            ),
          if (status == 'Pending' && passenger['request_context'] is Map)
            _RequestSummary(passenger['request_context'] as Map),
          if (editable || status == 'Active')
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed:
                    passenger['pickup_latitude'] != null &&
                        passenger['pickup_longitude'] != null
                    ? onNavigate
                    : onSetPickup,
                icon: Icon(
                  passenger['pickup_latitude'] != null &&
                          passenger['pickup_longitude'] != null
                      ? Icons.map_outlined
                      : Icons.add_location_alt_outlined,
                ),
                label: Text(
                  passenger['pickup_latitude'] != null &&
                          passenger['pickup_longitude'] != null
                      ? 'Map & ETA'
                      : 'Set pickup on map',
                ),
              ),
            ),
          if (!editable && passenger['guardian'] != null)
            _DetailLine(
              icon: Icons.contact_phone_outlined,
              text: '${passenger['guardian']} · ${passenger['phone']}',
            ),
          if (editable && (allowedTransitions[status]?.isNotEmpty ?? false))
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: onUpdateStatus,
                child: const Text('Update status'),
              ),
            ),
        ],
      ),
    );
  }
}

class TripHistorySection extends StatelessWidget {
  const TripHistorySection({
    super.key,
    required this.history,
    required this.passengerName,
  });

  final List<Json> history;
  final String Function(String) passengerName;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const _SectionHeading(
        title: 'Trip history',
        subtitle: 'Completed trips and passenger activity',
      ),
      if (history.isEmpty)
        const GlassSurface(
          padding: EdgeInsets.all(20),
          child: Text('Completed trips will appear here.'),
        ),
      for (final trip in history)
        GlassSurface(
          child: ExpansionTile(
            title: Text(
              dateLabel(DateTime.parse(trip['started'].toString()).toLocal()),
            ),
            subtitle: Text(
              '${trip['route'] ?? 'Route'} · ${(trip['statuses'] as Map).length} passengers',
            ),
            children: [
              for (final event in (trip['events'] as List? ?? []))
                ListTile(
                  title: Text(
                    '${event['name'] ?? passengerName(event['passenger'].toString())} · ${event['status']}',
                  ),
                  subtitle: Text(event['time'].toString()),
                ),
            ],
          ),
        ),
    ],
  );
}

class DriverProfileSection extends StatelessWidget {
  const DriverProfileSection({
    super.key,
    required this.state,
    required this.onTrip,
  });

  final Json state;
  final bool onTrip;

  @override
  Widget build(BuildContext context) {
    final name = state['driver'].toString();
    final email = state['driver_email']?.toString();
    final phone = state['driver_phone']?.toString();
    final license = state['driver_license']?.toString();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _SectionHeading(
          title: 'Profile',
          subtitle: 'Driver and vehicle information',
        ),
        GlassSurface(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              CircleAvatar(
                radius: 38,
                backgroundColor: const Color(0xffdcefdc),
                child: Text(
                  name.isEmpty ? '?' : name.substring(0, 1).toUpperCase(),
                  style: const TextStyle(
                    color: dark,
                    fontSize: 32,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                name,
                style: const TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              const Text('MySkoller driver', style: TextStyle(color: muted)),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _ProfileSection(
          title: 'Driver information',
          icon: Icons.badge_outlined,
          children: [
            _ProfileDetail(Icons.person_outline, 'Full name', name),
            if (email != null && email.isNotEmpty)
              _ProfileDetail(Icons.email_outlined, 'Email', email),
            if (phone != null && phone.isNotEmpty)
              _ProfileDetail(Icons.phone_outlined, 'Phone', phone),
            if (license != null && license.isNotEmpty)
              _ProfileDetail(
                Icons.credit_card_outlined,
                'Driver licence',
                license,
              ),
          ],
        ),
        const SizedBox(height: 12),
        _ProfileSection(
          title: 'Car information',
          icon: Icons.directions_car_outlined,
          children: [
            _ProfileDetail(
              Icons.directions_car_filled_outlined,
              'Vehicle',
              state['vehicle'].toString(),
            ),
            _ProfileDetail(
              Icons.route_outlined,
              'Assigned route',
              state['route'].toString(),
            ),
            _ProfileDetail(
              Icons.event_seat_outlined,
              'Passenger seats',
              state['vehicle_seats'] == null
                  ? 'Not configured'
                  : '${state['vehicle_seats']} seats',
            ),
            _ProfileDetail(
              Icons.star_outline,
              'Driver rating',
              state['driver_rating'] == null
                  ? 'Not configured'
                  : '${state['driver_rating']} / 5',
            ),
            _ProfileDetail(
              Icons.verified_outlined,
              'Vehicle status',
              onTrip ? 'On trip' : 'Ready',
            ),
          ],
        ),
      ],
    );
  }
}

class MoreSection extends StatelessWidget {
  const MoreSection({
    super.key,
    required this.onPassengers,
    required this.onHistory,
    required this.onProfile,
  });

  final VoidCallback onPassengers;
  final VoidCallback onHistory;
  final VoidCallback onProfile;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const _SectionHeading(
        title: 'More',
        subtitle: 'Other driver tools and account details',
      ),
      _MoreLink(
        icon: Icons.people_outline,
        title: 'Passengers',
        subtitle: 'Assigned passengers and pickup details',
        onTap: onPassengers,
      ),
      _MoreLink(
        icon: Icons.history,
        title: 'History',
        subtitle: 'Completed trips',
        onTap: onHistory,
      ),
      _MoreLink(
        icon: Icons.person_outline,
        title: 'Profile',
        subtitle: 'Driver and car information',
        onTap: onProfile,
      ),
    ],
  );
}

class _MoreLink extends StatelessWidget {
  const _MoreLink({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GlassSurface(
    child: Material(
      type: MaterialType.transparency,
      child: ListTile(
        leading: Icon(icon, color: green),
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    ),
  );
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.headlineMedium
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 4),
        Text(subtitle, style: const TextStyle(color: muted)),
      ],
    ),
  );
}

class _Stat extends StatelessWidget {
  const _Stat(this.number, this.label, this.icon);

  final String number;
  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) => GlassSurface(
    padding: const EdgeInsets.all(12),
    borderRadius: 16,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: green),
        const SizedBox(height: 8),
        Text(
          number,
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
        ),
        Text(label, style: const TextStyle(color: muted, fontSize: 12)),
      ],
    ),
  );
}

class _DetailLine extends StatelessWidget {
  const _DetailLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 5),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 17, color: muted),
        const SizedBox(width: 8),
        Expanded(
          child: Text(text, style: const TextStyle(color: muted)),
        ),
      ],
    ),
  );
}

class _RequestSummary extends StatelessWidget {
  const _RequestSummary(this.request);

  final Map request;

  @override
  Widget build(BuildContext context) {
    final seats = request['vehicle_seats'];
    final rating = request['driver_rating'];
    final count = request['current_passenger_count'];
    return SizedBox(
      width: double.infinity,
      child: GlassSurface(
        margin: const EdgeInsets.only(top: 12),
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              request['demo_values'] == true
                  ? 'Request details · demo preview'
                  : 'Request details',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              '${count ?? 0} passengers currently onboard · '
              '${seats ?? 'Seats not configured'} seats · '
              '${rating == null ? 'Rating not configured' : '$rating / 5 driver rating'}',
              style: const TextStyle(color: muted, fontSize: 12),
            ),
            const SizedBox(height: 4),
            const Text(
              'Passenger-app notification is not connected yet.',
              style: TextStyle(color: muted, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileSection extends StatelessWidget {
  const _ProfileSection({
    required this.title,
    required this.icon,
    required this.children,
  });

  final String title;
  final IconData icon;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => GlassSurface(
    padding: const EdgeInsets.all(16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: green),
            const SizedBox(width: 8),
            Text(
              title,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ...children,
      ],
    ),
  );
}

class _ProfileDetail extends StatelessWidget {
  const _ProfileDetail(this.icon, this.label, this.value);

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 10),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 19, color: muted),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(color: muted, fontSize: 12)),
              const SizedBox(height: 2),
              Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ],
    ),
  );
}
