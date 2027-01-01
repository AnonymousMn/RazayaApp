import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:flutter_application_1/open_street_map.dart';

void main() {
  test('searches Nominatim and parses address coordinates', () async {
    Uri? requestedUri;
    Map<String, String>? requestHeaders;
    var requestCount = 0;
    final service = OpenStreetMapGeocodingService(
      endpoint: Uri.parse('https://nominatim.test'),
      client: MockClient((request) async {
        requestCount++;
        requestedUri = request.url;
        requestHeaders = request.headers;
        return http.Response(
          jsonEncode([
            {
              'display_name': 'Hatfield, Pretoria, South Africa',
              'lat': '-25.7500',
              'lon': '28.2333',
            },
          ]),
          200,
        );
      }),
    );
    addTearDown(service.dispose);

    final results = await service.search('Hatfield');

    expect(requestedUri!.host, 'nominatim.test');
    expect(requestedUri!.path, '/search');
    expect(requestedUri!.queryParameters['q'], 'Hatfield');
    expect(requestedUri!.queryParameters['format'], 'jsonv2');
    expect(
      requestHeaders!.entries.any(
        (entry) =>
            entry.key.toLowerCase() == 'user-agent' &&
            entry.value.startsWith('RazayaApp/'),
      ),
      isTrue,
    );
    expect(results, hasLength(1));
    expect(results.single.displayName, 'Hatfield, Pretoria, South Africa');
    expect(results.single.latitude, -25.75);
    expect(results.single.longitude, 28.2333);
    await service.search('hatfield');
    expect(requestCount, 1);
  });

  test('does not request suggestions for short queries', () async {
    var requestCount = 0;
    final service = OpenStreetMapGeocodingService(
      client: MockClient((_) async {
        requestCount++;
        return http.Response('[]', 200);
      }),
    );
    addTearDown(service.dispose);

    expect(await service.search('St'), isEmpty);
    expect(requestCount, 0);
  });

  test('requires a configured private endpoint', () async {
    var requestCount = 0;
    final service = OpenStreetMapGeocodingService(
      client: MockClient((_) async {
        requestCount++;
        return http.Response('[]', 200);
      }),
    );
    addTearDown(service.dispose);

    await expectLater(
      service.search('Hatfield'),
      throwsA(isA<OpenStreetMapException>()),
    );
    expect(requestCount, 0);
  });
}
