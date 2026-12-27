import 'dart:convert';
import 'dart:math' as math;

import 'package:http/http.dart' as http;

typedef Json = Map<String, dynamic>;

abstract class Operations {
  Future<Json> load();
  Future<Json> act(String action, Json data);
}

class ApiOperations implements Operations {
  ApiOperations(this.baseUrl, this.token);
  final String baseUrl;
  final String token;

  Future<Json> request(String path, [Json? body]) async {
    final uri = Uri.parse('$baseUrl$path');
    final headers = {
      'Content-Type': 'application/json',
      if (token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
    final response =
        await (body == null
                ? http.get(uri, headers: headers)
                : http.post(uri, headers: headers, body: jsonEncode(body)))
            .timeout(Duration(seconds: path == '/action' ? 30 : 15));
    final result = jsonDecode(response.body) as Json;
    if (response.statusCode >= 400) {
      throw Exception(result['error'] ?? 'Request failed');
    }
    return result;
  }

  @override
  Future<Json> load() => request('/state');
  @override
  Future<Json> act(String action, Json data) =>
      request('/action', {'action': action, 'data': data});
}

class DemoOperations implements Operations {
  final Json state = {
    'driver': 'Thami Mokoena',
    'driver_email': 'thami.mokoena@example.com',
    'driver_phone': '082 555 0100',
    'driver_license': 'SA 123456789',
    'vehicle': 'Toyota Quantum · GP 482 731',
    'vehicle_seats': 14,
    'driver_rating': 4.8,
    'route': 'Soshanguve → Pretoria',
    'trip': null,
    'history': <Json>[],
    'passengers': <Json>[
      {
        'id': '1',
        'name': 'Lerato Nkosi',
        'pickup': 'Soshanguve Block F',
        'pickup_latitude': -25.5106,
        'pickup_longitude': 28.0952,
        'destination': 'Pretoria Boys',
        'account': 'Active',
        'guardian': 'Nomsa Nkosi',
        'phone': '082 000 0101',
      },
      {
        'id': '2',
        'name': 'Kagiso Molefe',
        'pickup': 'Soshanguve Block H',
        'pickup_latitude': -25.5024,
        'pickup_longitude': 28.1151,
        'destination': 'Pretoria Boys',
        'account': 'Active',
        'guardian': 'Mpho Molefe',
        'phone': '082 000 0102',
      },
      {
        'id': '3',
        'name': 'Ayanda Dlamini',
        'pickup': 'Mabopane Station',
        'pickup_latitude': -25.4950,
        'pickup_longitude': 28.0775,
        'destination': 'Pretoria Girls',
        'account': 'Active',
        'guardian': 'Zanele Dlamini',
        'phone': '082 000 0103',
      },
      {
        'id': '4',
        'name': 'Neo Maseko',
        'pickup': 'Pretoria North',
        'destination': 'Pretoria Girls',
        'account': 'Pending',
        'guardian': 'Thabo Maseko',
        'phone': '082 000 0104',
      },
    ],
  };
  Json copy() {
    final result = jsonDecode(jsonEncode(state)) as Json;
    for (final passenger in (result['passengers'] as List).cast<Json>()) {
      final eta = passenger['eta'] as Json?;
      final expiresAt = DateTime.tryParse(eta?['expires_at']?.toString() ?? '');
      if (expiresAt != null && !expiresAt.isAfter(DateTime.now().toUtc())) {
        passenger['eta'] = null;
      }
    }
    return result;
  }

  @override
  Future<Json> load() async => copy();
  @override
  Future<Json> act(String action, Json data) async {
    final passengers = state['passengers'] as List<Json>;
    final history = state['history'] as List<Json>;
    var trip = state['trip'] as Json?;
    final now = DateTime.now().toUtc().toIso8601String();
    switch (action) {
      case 'register':
        final requestContext = Map<String, dynamic>.from(
          data['request_context'] as Map? ?? {},
        )..['notification_status'] = 'not_connected';
        passengers.add({
          ...data,
          'id': '${DateTime.now().microsecondsSinceEpoch}',
          'account': 'Pending',
          'eta': null,
          'request_context': requestContext,
        });
      case 'pickup_location':
        final passenger = passengers
            .where((p) => p['id'].toString() == data['id'].toString())
            .firstOrNull;
        if (passenger == null) throw Exception('Passenger not found');
        final latitude = (data['latitude'] as num).toDouble();
        final longitude = (data['longitude'] as num).toDouble();
        if (latitude < -90 ||
            latitude > 90 ||
            longitude < -180 ||
            longitude > 180) {
          throw Exception('Pickup coordinates are outside valid map ranges');
        }
        passenger['pickup_latitude'] = latitude;
        passenger['pickup_longitude'] = longitude;
        passenger['eta'] = null;
      case 'eta':
        final passenger = passengers
            .where((p) => p['id'].toString() == data['id'].toString())
            .firstOrNull;
        if (passenger == null) throw Exception('Passenger not found');
        final latitude = double.tryParse(
          passenger['pickup_latitude']?.toString() ?? '',
        );
        final longitude = double.tryParse(
          passenger['pickup_longitude']?.toString() ?? '',
        );
        if (latitude == null || longitude == null) {
          throw Exception('Passenger pickup location is not set');
        }
        final originLatitude = (data['latitude'] as num).toDouble();
        final originLongitude = (data['longitude'] as num).toDouble();
        final expires = DateTime.now().toUtc().add(const Duration(minutes: 25));
        passenger['eta'] = {
          'minutes': 25,
          'distance_meters': _distanceMeters(
            originLatitude,
            originLongitude,
            latitude,
            longitude,
          ),
          'route_points': [
            [originLatitude, originLongitude],
            [latitude, longitude],
          ],
          'expires_at': expires.toIso8601String(),
        };
      case 'start':
        if (trip != null) {
          throw Exception('A trip is already running');
        }
        if (!passengers.any((p) => p['account'] == 'Active')) {
          throw Exception('No active passengers');
        }
        trip = {
          'id': now,
          'started': now,
          'route': state['route'],
          'vehicle': state['vehicle'],
          'events': <Json>[],
          'statuses': {
            for (final p in passengers)
              if (p['account'] == 'Active') p['id']: 'Waiting',
          },
        };
        state['trip'] = trip;
      case 'status':
        if (trip == null) throw Exception('Start a trip first');
        final statuses = trip['statuses'] as Map;
        final id = data['id'];
        final next = data['status'];
        if (!(allowedTransitions[statuses[id]]?.contains(next) ?? false)) {
          throw Exception('Invalid status change');
        }
        statuses[id] = next;
        (trip['events'] as List<Json>).add({
          'passenger': id,
          'status': next,
          'time': now,
        });
      case 'complete':
        if (trip == null ||
            (trip['statuses'] as Map).values.any(
              (s) => !terminalStatuses.contains(s),
            )) {
          throw Exception('Resolve every passenger before completing the trip');
        }
        history.insert(0, {...trip, 'completed': now});
        state['trip'] = null;
      default:
        throw Exception('Unknown action');
    }
    return copy();
  }
}

int _distanceMeters(
  double latitude1,
  double longitude1,
  double latitude2,
  double longitude2,
) {
  const earthRadius = 6371000.0;
  final deltaLatitude = _radians(latitude2 - latitude1);
  final deltaLongitude = _radians(longitude2 - longitude1);
  final a =
      math.sin(deltaLatitude / 2) * math.sin(deltaLatitude / 2) +
      math.cos(_radians(latitude1)) *
          math.cos(_radians(latitude2)) *
          math.sin(deltaLongitude / 2) *
          math.sin(deltaLongitude / 2);
  return (earthRadius * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a))).round();
}

double _radians(double value) => value * math.pi / 180;

const terminalStatuses = {'Dropped off', 'Absent', 'Cancelled'};
const allowedTransitions = <String, Set<String>>{
  'Waiting': {'Collected', 'Absent', 'Cancelled'},
  'Collected': {'Onboard', 'Dropped off'},
  'Onboard': {'Dropped off'},
  'Dropped off': {},
  'Absent': {},
  'Cancelled': {},
};
