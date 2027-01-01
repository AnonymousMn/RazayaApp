import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../app_theme.dart';
import '../driver_utils.dart';
import '../osm_map.dart';
import '../operations.dart';

const _defaultPickupCenter = LatLng(-25.7479, 28.2293);

class PickupMapPicker extends StatefulWidget {
  const PickupMapPicker({super.key, this.initialPosition});
  final LatLng? initialPosition;

  @override
  State<PickupMapPicker> createState() => _PickupMapPickerState();
}

class _PickupMapPickerState extends State<PickupMapPicker> {
  late LatLng? selected = widget.initialPosition;
  late final LatLng center = widget.initialPosition ?? _defaultPickupCenter;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Choose pickup point')),
    body: Stack(
      children: [
        OsmMap(
          initialCenter: center,
          initialZoom: 12,
          onTap: (position) => setState(() => selected = position),
          markers: [
            if (selected != null)
              OsmMapMarker(
                point: selected!,
                child: const Icon(
                  Icons.location_pin,
                  color: Color(0xff2878c8),
                  size: 42,
                ),
              ),
          ],
        ),
        Positioned(
          left: 16,
          right: 16,
          bottom: 20,
          child: SafeArea(
            child: FilledButton.icon(
              onPressed: selected == null
                  ? null
                  : () => Navigator.pop(context, selected),
              icon: const Icon(Icons.check),
              label: Text(
                selected == null
                    ? 'Tap the map to set pickup'
                    : 'Save pickup point',
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class PickupMapPage extends StatefulWidget {
  const PickupMapPage({
    super.key,
    required this.operations,
    required this.passenger,
    required this.demo,
  });

  final Operations operations;
  final Json passenger;
  final bool demo;

  @override
  State<PickupMapPage> createState() => _PickupMapPageState();
}

class _PickupMapPageState extends State<PickupMapPage> {
  LatLng? driverPosition;
  Map? eta;
  String? error;
  bool busy = false;

  LatLng get pickupPosition => LatLng(
    (widget.passenger['pickup_latitude'] as num).toDouble(),
    (widget.passenger['pickup_longitude'] as num).toDouble(),
  );

  @override
  void initState() {
    super.initState();
    eta = null;
    refreshEta();
  }

  Future<void> refreshEta() async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final position = await currentDriverPosition();
      final origin = LatLng(position.latitude, position.longitude);
      final result = await widget.operations.act('eta', {
        'id': widget.passenger['id'].toString(),
        'latitude': origin.latitude,
        'longitude': origin.longitude,
      });
      final records = (result['passengers'] as List? ?? []).cast<Json>();
      final passenger = records.firstWhere(
        (p) => p['id'].toString() == widget.passenger['id'].toString(),
      );
      if (!mounted) return;
      setState(() {
        driverPosition = origin;
        eta = passenger['eta'] as Map?;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          eta = null;
          error = cleanError(e);
        });
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  List<LatLng> get routePoints {
    final points = eta?['route_points'] as List? ?? [];
    return [
      for (final point in points)
        if (point is List && point.length == 2)
          LatLng((point[0] as num).toDouble(), (point[1] as num).toDouble()),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final points = [
      ?driverPosition,
      pickupPosition,
    ];
    return Scaffold(
      appBar: AppBar(title: Text('Pickup · ${widget.passenger['name']}')),
      body: Column(
        children: [
          Expanded(
            child: OsmMap(
              initialCenter: mapCenterFor(points, _defaultPickupCenter),
              initialZoom: mapZoomFor(points, fallback: 13),
              markers: [
                if (driverPosition != null)
                  OsmMapMarker(
                    point: driverPosition!,
                    child: const Icon(
                      Icons.directions_bus,
                      color: dark,
                      size: 34,
                    ),
                  ),
                OsmMapMarker(
                  point: pickupPosition,
                  child: const Icon(
                    Icons.location_pin,
                    color: Color(0xff2878c8),
                    size: 42,
                  ),
                ),
              ],
              routePoints: routePoints,
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (eta != null) ...[
                  Text(
                    'Estimated arrival · ${eta!['minutes']} minutes',
                    style: Theme.of(context).textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${(((eta!['distance_meters'] as num?)?.toDouble() ?? 0) / 1000).toStringAsFixed(1)} km · ETA is stored for 25 minutes',
                    style: const TextStyle(color: muted),
                  ),
                ] else
                  Text(
                    widget.demo
                        ? 'Driving ETA is unavailable in demo mode. Connect to the server to use configured road routing.'
                        : 'A road ETA is unavailable until your location and routing service are ready.',
                    style: TextStyle(color: muted),
                  ),
                if (error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: busy ? null : refreshEta,
                  icon: Icon(busy ? Icons.hourglass_top : Icons.refresh),
                  label: Text(
                    busy ? 'Getting location and ETA…' : 'Refresh ETA',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
