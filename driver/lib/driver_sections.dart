import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';
import 'driver_utils.dart';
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

  @override
  Widget build(BuildContext context) {
    final allResolved = statuses.values.every(terminalStatuses.contains);
    final assigned = passengers
        .where((p) => statuses.containsKey(p['id'].toString()))
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SectionHeading(title: 'Trips', subtitle: route),
        if (trip != null) ...[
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
                'Could not get your location: $locationError. '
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
          for (final passenger in sortPassengersByProximity(assigned, location))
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
  });

  final Json passenger;
  final String status;
  final bool editable;
  final double? distanceFromDriver;
  final VoidCallback? onUpdateStatus;
  final VoidCallback? onSetPickup;
  final VoidCallback? onNavigate;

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
