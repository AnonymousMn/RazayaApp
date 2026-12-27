import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../app_theme.dart';
import '../driver_utils.dart';
import '../operations.dart';

bool get _supportsGoogleMaps =>
    kIsWeb ||
    defaultTargetPlatform == TargetPlatform.android ||
    defaultTargetPlatform == TargetPlatform.iOS;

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
    body: _supportsGoogleMaps
        ? Stack(
            children: [
              GoogleMap(
                initialCameraPosition: CameraPosition(target: center, zoom: 12),
                onTap: (position) => setState(() => selected = position),
                markers: {
                  if (selected != null)
                    Marker(
                      markerId: const MarkerId('pickup'),
                      position: selected!,
                      infoWindow: const InfoWindow(title: 'Passenger pickup'),
                    ),
                },
                myLocationButtonEnabled: false,
                zoomControlsEnabled: false,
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
          )
        : const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text('Google Maps is available on Android, iOS and web.'),
            ),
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
  GoogleMapController? controller;

  LatLng get pickupPosition => LatLng(
    (widget.passenger['pickup_latitude'] as num).toDouble(),
    (widget.passenger['pickup_longitude'] as num).toDouble(),
  );

  @override
  void initState() {
    super.initState();
    eta = widget.passenger['eta'] as Map?;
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
      await _fitMap(origin);
    } catch (e) {
      if (mounted) setState(() => error = cleanError(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _fitMap(LatLng origin) async {
    final map = controller;
    if (map == null) return;
    final target = pickupPosition;
    if ((origin.latitude - target.latitude).abs() < 0.0001 &&
        (origin.longitude - target.longitude).abs() < 0.0001) {
      await map.animateCamera(CameraUpdate.newLatLngZoom(origin, 15));
      return;
    }
    await map.animateCamera(
      CameraUpdate.newLatLngBounds(
        LatLngBounds(
          southwest: LatLng(
            math.min(origin.latitude, target.latitude),
            math.min(origin.longitude, target.longitude),
          ),
          northeast: LatLng(
            math.max(origin.latitude, target.latitude),
            math.max(origin.longitude, target.longitude),
          ),
        ),
        56,
      ),
    );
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
    final position = driverPosition ?? pickupPosition;
    return Scaffold(
      appBar: AppBar(title: Text('Pickup · ${widget.passenger['name']}')),
      body: Column(
        children: [
          Expanded(
            child: _supportsGoogleMaps
                ? GoogleMap(
                    initialCameraPosition: CameraPosition(
                      target: position,
                      zoom: 13,
                    ),
                    onMapCreated: (value) {
                      controller = value;
                      final current = driverPosition;
                      if (current != null) _fitMap(current);
                    },
                    markers: {
                      if (driverPosition != null)
                        Marker(
                          markerId: const MarkerId('driver'),
                          position: driverPosition!,
                          infoWindow: const InfoWindow(title: 'Your location'),
                        ),
                      Marker(
                        markerId: const MarkerId('pickup'),
                        position: pickupPosition,
                        infoWindow: InfoWindow(
                          title: widget.passenger['name'].toString(),
                          snippet: 'Passenger pickup point',
                        ),
                      ),
                    },
                    polylines: {
                      if (routePoints.length > 1)
                        Polyline(
                          polylineId: const PolylineId('route'),
                          points: routePoints,
                          color: green,
                          width: 5,
                        ),
                    },
                    myLocationButtonEnabled: true,
                    myLocationEnabled: driverPosition != null,
                  )
                : const Center(
                    child: Text(
                      'Google Maps is available on Android, iOS and web.',
                    ),
                  ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (eta != null) ...[
                  Text(
                    '${widget.demo ? 'Demo ETA' : 'Estimated arrival'} · '
                    '${eta!['minutes']} minutes',
                    style: Theme.of(context).textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${(((eta!['distance_meters'] as num?)?.toDouble() ?? 0) / 1000).toStringAsFixed(1)} km · ETA is stored for 25 minutes',
                    style: const TextStyle(color: muted),
                  ),
                ] else
                  const Text(
                    'Get your current location to calculate and temporarily store the pickup ETA.',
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
