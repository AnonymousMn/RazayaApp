import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import 'operations.dart';

Future<Position> currentDriverPosition() async {
  if (!await Geolocator.isLocationServiceEnabled()) {
    throw Exception('Turn on location services.');
  }
  var permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied) {
    permission = await Geolocator.requestPermission();
  }
  if (permission == LocationPermission.denied ||
      permission == LocationPermission.deniedForever) {
    throw Exception('Location permission is needed for this feature.');
  }
  return Geolocator.getCurrentPosition(
    locationSettings: const LocationSettings(
      accuracy: LocationAccuracy.high,
      timeLimit: Duration(seconds: 15),
    ),
  );
}

double? pickupDistanceMeters(Json passenger, LatLng origin) {
  final latitude = double.tryParse(
    passenger['pickup_latitude']?.toString() ?? '',
  );
  final longitude = double.tryParse(
    passenger['pickup_longitude']?.toString() ?? '',
  );
  if (latitude == null || longitude == null) return null;
  return Geolocator.distanceBetween(
    origin.latitude,
    origin.longitude,
    latitude,
    longitude,
  );
}

List<Json> sortPassengersByProximity(List<Json> passengers, LatLng? origin) {
  if (origin == null) return List.of(passengers);
  final indexed = <({int index, Json passenger, double? distance})>[
    for (var index = 0; index < passengers.length; index++)
      (
        index: index,
        passenger: passengers[index],
        distance: pickupDistanceMeters(passengers[index], origin),
      ),
  ];
  indexed.sort((first, second) {
    if (first.distance == null) {
      return second.distance == null ? first.index.compareTo(second.index) : 1;
    }
    if (second.distance == null) return -1;
    final comparison = first.distance!.compareTo(second.distance!);
    return comparison == 0 ? first.index.compareTo(second.index) : comparison;
  });
  return indexed.map((entry) => entry.passenger).toList();
}

String cleanError(Object error) =>
    error.toString().replaceFirst('Exception: ', '');

String dateLabel(DateTime date) {
  const days = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${days[date.weekday - 1]}, ${date.day} ${months[date.month - 1]}';
}
