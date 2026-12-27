import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';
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
  GoogleMapController? controller;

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
  void didUpdateWidget(covariant PassengerMiniMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.passengers != widget.passengers) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_fitMap());
      });
    }
  }

  Future<void> _fitMap() async {
    final map = controller;
    final points = stops.map((stop) => stop.position).toList();
    if (map == null || points.isEmpty) return;

    final south = points
        .map((point) => point.latitude)
        .reduce((a, b) => math.min(a, b).toDouble());
    final north = points
        .map((point) => point.latitude)
        .reduce((a, b) => math.max(a, b).toDouble());
    final west = points
        .map((point) => point.longitude)
        .reduce((a, b) => math.min(a, b).toDouble());
    final east = points
        .map((point) => point.longitude)
        .reduce((a, b) => math.max(a, b).toDouble());

    if (points.length == 1 || north - south < 0.0001 || east - west < 0.0001) {
      await map.animateCamera(
        CameraUpdate.newLatLngZoom(
          LatLng((north + south) / 2, (east + west) / 2),
          14,
        ),
      );
      return;
    }

    await map.animateCamera(
      CameraUpdate.newLatLngBounds(
        LatLngBounds(
          southwest: LatLng(south, west),
          northeast: LatLng(north, east),
        ),
        48,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final locations = stops;
    final canShowMap =
        kIsWeb ||
        defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;
    final center = locations.isEmpty
        ? _defaultMapCenter
        : LatLng(
            locations
                    .map((stop) => stop.position.latitude)
                    .reduce((a, b) => a + b) /
                locations.length,
            locations
                    .map((stop) => stop.position.longitude)
                    .reduce((a, b) => a + b) /
                locations.length,
          );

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
            if (canShowMap)
              GoogleMap(
                initialCameraPosition: CameraPosition(target: center, zoom: 11),
                onMapCreated: (value) {
                  controller = value;
                  unawaited(_fitMap());
                },
                markers: {
                  for (final stop in locations)
                    Marker(
                      markerId: MarkerId(stop.id),
                      position: stop.position,
                      icon: BitmapDescriptor.defaultMarkerWithHue(
                        BitmapDescriptor.hueAzure,
                      ),
                      infoWindow: InfoWindow(
                        title: stop.name,
                        snippet: stop.pickup,
                      ),
                    ),
                },
                gestureRecognizers: {
                  Factory<OneSequenceGestureRecognizer>(
                    () => EagerGestureRecognizer(),
                  ),
                },
                zoomControlsEnabled: false,
                myLocationButtonEnabled: false,
                mapToolbarEnabled: false,
              )
            else
              const ColoredBox(
                color: Color(0xffe8eee8),
                child: Center(
                  child: Text(
                    'Passenger map is available on Android, iOS and web.',
                  ),
                ),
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
