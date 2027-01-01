import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

class OpenStreetMapPlace {
  const OpenStreetMapPlace({
    required this.displayName,
    required this.latitude,
    required this.longitude,
  });

  factory OpenStreetMapPlace.fromJson(Map<String, dynamic> json) {
    final displayName = json['display_name'];
    final latitude = double.tryParse('${json['lat']}');
    final longitude = double.tryParse('${json['lon']}');
    if (displayName is! String || latitude == null || longitude == null) {
      throw const FormatException('Invalid OpenStreetMap search result.');
    }

    return OpenStreetMapPlace(
      displayName: displayName,
      latitude: latitude,
      longitude: longitude,
    );
  }

  final String displayName;
  final double latitude;
  final double longitude;
}

class OpenStreetMapException implements Exception {
  const OpenStreetMapException(this.message);

  final String message;

  @override
  String toString() => message;
}

class OpenStreetMapGeocodingService {
  OpenStreetMapGeocodingService({http.Client? client, Uri? endpoint})
    : _client = client ?? http.Client(),
      _endpoint = endpoint ?? _configuredEndpoint;

  static const _configuredUrl = String.fromEnvironment('OSM_NOMINATIM_URL');
  static final Uri? _configuredEndpoint = _configuredUrl.isEmpty
      ? null
      : Uri.tryParse(_configuredUrl);

  final http.Client _client;
  final Uri? _endpoint;
  Future<void> _requestQueue = Future<void>.value();
  DateTime? _lastRequestAt;
  final Map<String, List<OpenStreetMapPlace>> _cache = {};

  Future<List<OpenStreetMapPlace>> search(String query) {
    final normalizedQuery = query.trim();
    if (normalizedQuery.length < 3) {
      return Future<List<OpenStreetMapPlace>>.value(const []);
    }
    if (!_isEndpointConfigured) {
      return Future<List<OpenStreetMapPlace>>.error(
        const OpenStreetMapException(
          'Address search is not configured. Set OSM_NOMINATIM_URL to your '
          'self-hosted Nominatim endpoint.',
        ),
      );
    }

    final cacheKey = normalizedQuery.toLowerCase();
    final cached = _cache[cacheKey];
    if (cached != null) return Future<List<OpenStreetMapPlace>>.value(cached);

    final completer = Completer<List<OpenStreetMapPlace>>();
    _requestQueue = _requestQueue.then((_) async {
      final queuedResult = _cache[cacheKey];
      if (queuedResult != null) {
        completer.complete(queuedResult);
        return;
      }

      final lastRequestAt = _lastRequestAt;
      if (lastRequestAt != null) {
        final remaining =
            const Duration(seconds: 1) -
            DateTime.now().difference(lastRequestAt);
        if (remaining > Duration.zero) await Future<void>.delayed(remaining);
      }

      _lastRequestAt = DateTime.now();
      try {
        final results = await _search(normalizedQuery);
        _cache[cacheKey] = results;
        completer.complete(results);
      } on Exception catch (error, stackTrace) {
        completer.completeError(error, stackTrace);
      } on Error catch (error, stackTrace) {
        completer.completeError(error, stackTrace);
      }
    });
    return completer.future;
  }

  bool get _isEndpointConfigured {
    final endpoint = _endpoint;
    if (endpoint == null || !endpoint.hasAuthority) return false;
    if (endpoint.scheme == 'https') return true;
    return endpoint.scheme == 'http' &&
        const {'localhost', '127.0.0.1', '10.0.2.2'}.contains(endpoint.host);
  }

  Future<List<OpenStreetMapPlace>> _search(String query) async {
    final endpoint = _endpoint!;
    final basePath = endpoint.path.replaceFirst(RegExp(r'/+$'), '');
    final uri = endpoint.replace(
      path: '$basePath/search',
      queryParameters: {
        'q': query,
        'format': 'jsonv2',
        'addressdetails': '1',
        'limit': '5',
      },
    );

    late final http.Response response;
    try {
      response = await _client
          .get(
            uri,
            headers: const {
              'Accept': 'application/json',
              'User-Agent': 'RazayaApp/1.0 (OpenStreetMap address search)',
            },
          )
          .timeout(const Duration(seconds: 10));
    } on http.ClientException {
      throw const OpenStreetMapException(
        'Could not reach OpenStreetMap. Check your connection and try again.',
      );
    } on TimeoutException {
      throw const OpenStreetMapException(
        'OpenStreetMap took too long to respond. Try again.',
      );
    }

    if (response.statusCode != 200) {
      throw const OpenStreetMapException(
        'Address search is temporarily unavailable. Try again later.',
      );
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! List) {
      throw const FormatException('Invalid OpenStreetMap search response.');
    }

    return decoded.map((result) {
      if (result is! Map) {
        throw const FormatException('Invalid OpenStreetMap search result.');
      }
      return OpenStreetMapPlace.fromJson(Map<String, dynamic>.from(result));
    }).toList();
  }

  void dispose() => _client.close();
}
