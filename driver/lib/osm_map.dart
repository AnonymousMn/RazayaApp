import 'dart:math' as math;

import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import 'app_theme.dart';

class OsmMapMarker {
  const OsmMapMarker({required this.point, required this.child});

  final LatLng point;
  final Widget child;
}

class OsmMap extends StatefulWidget {
  const OsmMap({
    super.key,
    required this.initialCenter,
    this.initialZoom = 13,
    this.markers = const [],
    this.routePoints = const [],
    this.onTap,
    this.interactive = true,
  });

  static const tileUrl = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
  static const attribution = '© OpenStreetMap contributors';

  final LatLng initialCenter;
  final double initialZoom;
  final List<OsmMapMarker> markers;
  final List<LatLng> routePoints;
  final ValueChanged<LatLng>? onTap;
  final bool interactive;

  @override
  State<OsmMap> createState() => _OsmMapState();
}

class _OsmMapState extends State<OsmMap> {
  final MapController controller = MapController();
  bool mapReady = false;

  @override
  void didUpdateWidget(covariant OsmMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (mapReady && oldWidget.initialCenter != widget.initialCenter) {
      controller.move(widget.initialCenter, widget.initialZoom);
    }
  }

  @override
  Widget build(BuildContext context) => FlutterMap(
    mapController: controller,
    options: MapOptions(
      initialCenter: widget.initialCenter,
      initialZoom: widget.initialZoom,
      minZoom: 2,
      maxZoom: 19,
      interactionOptions: InteractionOptions(
        flags: widget.interactive ? InteractiveFlag.all : InteractiveFlag.none,
      ),
      onMapReady: () => mapReady = true,
      onTap: widget.onTap == null ? null : (_, point) => widget.onTap!(point),
    ),
    children: [
      TileLayer(
        urlTemplate: OsmMap.tileUrl,
        userAgentPackageName: 'com.myskoller.driver',
        maxNativeZoom: 19,
      ),
      if (widget.routePoints.length > 1)
        PolylineLayer(
          polylines: [
            Polyline(points: widget.routePoints, color: green, strokeWidth: 5),
          ],
        ),
      if (widget.markers.isNotEmpty)
        MarkerLayer(
          markers: [
            for (final marker in widget.markers)
              Marker(
                point: marker.point,
                width: 40,
                height: 48,
                child: marker.child,
              ),
          ],
        ),
      Positioned(
        right: 4,
        bottom: 4,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.9),
            borderRadius: BorderRadius.circular(4),
          ),
          child: InkWell(
            onTap: () => launchUrl(
              Uri.parse('https://www.openstreetmap.org/copyright'),
            ),
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 5, vertical: 3),
              child: Text(
                OsmMap.attribution,
                style: TextStyle(
                  fontSize: 10,
                  color: Color(0xff333333),
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
          ),
        ),
      ),
    ],
  );
}

LatLng mapCenterFor(Iterable<LatLng> points, LatLng fallback) {
  final coordinates = points.toList();
  if (coordinates.isEmpty) return fallback;
  final south = coordinates.map((point) => point.latitude).reduce(math.min);
  final north = coordinates.map((point) => point.latitude).reduce(math.max);
  final west = coordinates.map((point) => point.longitude).reduce(math.min);
  final east = coordinates.map((point) => point.longitude).reduce(math.max);
  return LatLng((south + north) / 2, (west + east) / 2);
}

double mapZoomFor(Iterable<LatLng> points, {double fallback = 12}) {
  final coordinates = points.toList();
  if (coordinates.length < 2) return fallback;
  final latitudeSpan =
      coordinates.map((point) => point.latitude).reduce(math.max) -
      coordinates.map((point) => point.latitude).reduce(math.min);
  final longitudeSpan =
      coordinates.map((point) => point.longitude).reduce(math.max) -
      coordinates.map((point) => point.longitude).reduce(math.min);
  final span = math.max(latitudeSpan, longitudeSpan);
  if (span < 0.003) return 15;
  if (span < 0.01) return 14;
  if (span < 0.03) return 12;
  if (span < 0.1) return 10;
  if (span < 0.3) return 8;
  return 6;
}
