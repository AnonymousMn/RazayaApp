import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';
import 'osm_map.dart';
import 'operations.dart';

const _defaultMapCenter = LatLng(-25.55, 28.12);

class PassengerMiniMap extends StatefulWidget {
  const PassengerMiniMap({
    super.key,
    required this.passengers,
    required this.demo,
  });

  final List<Json> passengers;
  final bool demo;

  @override
  State<PassengerMiniMap> createState() => _PassengerMiniMapState();
}

class _PassengerMiniMapState extends State<PassengerMiniMap> {
  List<_PassengerStop> get stops => widget.passengers
      .where((passenger) => passenger['account'] == 'Active')
      .map(_passengerStop)
      .whereType<_PassengerStop>()
      .toList();

  static _PassengerStop? _passengerStop(Json passenger) {
    final latitude = _coordinate(passenger['pickup_latitude']);
    final longitude = _coordinate(passenger['pickup_longitude']);
    if (latitude == null ||
        longitude == null ||
        latitude < -90 ||
        latitude > 90 ||
        longitude < -180 ||
        longitude > 180) {
      return null;
    }
    return _PassengerStop(
      id: passenger['id'].toString(),
      name: passenger['name']?.toString() ?? 'Passenger',
      pickup: passenger['pickup']?.toString() ?? 'Pickup location',
      position: LatLng(latitude, longitude),
    );
  }

  static double? _coordinate(Object? value) => value is num
      ? value.toDouble()
      : double.tryParse(value?.toString() ?? '');

  @override
  Widget build(BuildContext context) {
    final locations = stops;
    final points = locations.map((stop) => stop.position).toList();
    return Container(
      height: 224,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: Colors.white.withValues(alpha: 0.9)),
        boxShadow: [
          BoxShadow(
            color: dark.withValues(alpha: 0.2),
            blurRadius: 28,
            offset: const Offset(0, 12),
          ),
          BoxShadow(
            color: Colors.white.withValues(alpha: 0.7),
            blurRadius: 8,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(25),
        child: Stack(
          fit: StackFit.expand,
          children: [
            OsmMap(
              initialCenter: mapCenterFor(points, _defaultMapCenter),
              initialZoom: mapZoomFor(points, fallback: 11),
              markers: [
                for (final stop in locations)
                  OsmMapMarker(
                    point: stop.position,
                    child: Tooltip(
                      message: '${stop.name} · ${stop.pickup}',
                      child: const Icon(
                        Icons.location_pin,
                        color: Color(0xff2878c8),
                        size: 38,
                      ),
                    ),
                  ),
              ],
            ),
            Positioned(
              top: 12,
              left: 12,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.94),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.95),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: dark.withValues(alpha: 0.12),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 13,
                      vertical: 8,
                    ),
                    child: Text(
                      widget.demo
                          ? 'SAMPLE AREAS · ${locations.length}'
                          : 'PASSENGER PICKUPS · ${locations.length}',
                      style: const TextStyle(
                        color: dark,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (locations.isEmpty)
              Positioned.fill(
                child: IgnorePointer(
                  child: Center(
                    child: Container(
                      margin: const EdgeInsets.all(24),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.9),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: const Text(
                        'Set passenger pickup points to see them on the map.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: muted),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _PassengerStop {
  const _PassengerStop({
    required this.id,
    required this.name,
    required this.pickup,
    required this.position,
  });

  final String id;
  final String name;
  final String pickup;
  final LatLng position;
}
