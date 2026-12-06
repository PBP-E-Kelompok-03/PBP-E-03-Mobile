import 'dart:async';

import 'package:dibuang_sayang_mobile/features/location_map/models/restaurant_location.dart';
import 'package:dibuang_sayang_mobile/features/location_map/services/external_navigation_service.dart';
import 'package:dibuang_sayang_mobile/features/location_map/services/location_map_service.dart';
import 'package:flutter_test/flutter_test.dart';

import 'location_map_fixtures.dart';

void main() {
  test('Parses the verified backend fields including decimal string price', () {
    final restaurant = RestaurantLocation.fromJson(restaurantJson());
    expect(restaurant.id, 1);
    expect(restaurant.name, 'Warung Margonda');
    expect(restaurant.latitude, -6.36);
    expect(restaurant.longitude, 106.83);
    expect(restaurant.minimumPrice, 15000);
    expect(restaurant.availableStock, 3);
    expect(restaurant.availabilityLabel, '3 paket tersedia');
    expect(restaurant.imageUrl, '/static/map/restaurant-placeholder.svg');
  });

  test(
    'Zero coordinates and zero price are valid; missing price stays null',
    () {
      final free = RestaurantLocation.fromJson(
        restaurantJson({'lat': '0', 'lng': 0, 'min_discount_price': 0}),
      );
      expect(free.latitude, 0);
      expect(free.longitude, 0);
      expect(free.minimumPrice, 0);
      final missing = RestaurantLocation.fromJson(
        restaurantJson({
          'min_discount_price': null,
          'alamat': null,
          'available_stock': null,
          'directions_url': null,
          'image_url': null,
        }),
      );
      expect(missing.minimumPrice, isNull);
      expect(missing.availableStock, isNull);
      expect(missing.address, 'Alamat belum tersedia');
      expect(missing.directionsUrl, isNull);
    },
  );

  for (final invalid in <Map<String, dynamic>>[
    {'lat': null},
    {'lat': 91},
    {'lat': -91},
    {'lng': 181},
    {'lng': -181},
    {'lng': 'NaN'},
    {'lat': double.infinity},
    {'lat': true},
    {'id': 0},
    {'id': 1.5},
    {'nama': '  '},
  ]) {
    test('Rejects invalid location/identity: $invalid', () {
      expect(
        () => RestaurantLocation.fromJson(restaurantJson(invalid)),
        throwsFormatException,
      );
    });
  }

  test('Invalid optional prices do not become free meals', () {
    for (final price in ['NaN', 'bad', -1, double.infinity]) {
      expect(
        RestaurantLocation.fromJson(
          restaurantJson({'min_discount_price': price}),
        ).minimumPrice,
        isNull,
      );
    }
  });

  test('Stock outside pickup is distinct from sold out', () {
    final outside = RestaurantLocation.fromJson(
      restaurantJson({
        'available_stock': 0,
        'has_stock': true,
        'is_available': false,
        'stock_status': 'unavailable',
        'min_discount_price': null,
      }),
    );
    expect(outside.hasStock, isTrue);
    expect(outside.availableNow, isFalse);
    expect(outside.availabilityLabel, 'Di luar waktu pickup');
    final soldOut = RestaurantLocation.fromJson(
      restaurantJson({
        'available_stock': 0,
        'has_stock': false,
        'is_available': false,
        'stock_status': 'sold_out',
        'min_discount_price': null,
      }),
    );
    expect(soldOut.availabilityLabel, 'Stok habis');
  });

  test(
    'Service uses the real endpoint and skips bad/duplicate rows explicitly',
    () async {
      final request = FakeMapRequest(
        (_) async => {
          'restaurants': [
            restaurantJson(),
            restaurantJson({'id': 2, 'lat': null}),
            restaurantJson(),
            null,
          ],
        },
      );
      final result = await LocationMapService(
        request,
        apiBaseUrl: 'https://backend.example/',
      ).fetchRestaurants();
      expect(request.requestedUrls, [
        'https://backend.example/map/restaurants/',
      ]);
      expect(result.restaurants.single.id, 1);
      expect(result.skippedCount, 3);
    },
  );

  test('A genuinely empty backend remains empty', () async {
    final request = FakeMapRequest((_) async => {'restaurants': []});
    expect(
      (await LocationMapService(request).fetchRestaurants()).restaurants,
      isEmpty,
    );
  });

  test('Malformed response is an error, not an empty list', () async {
    for (final response in [
      [],
      {'error': 'Unavailable'},
      {'restaurants': null},
      '<html>',
    ]) {
      final request = FakeMapRequest((_) async => response);
      await expectLater(
        LocationMapService(request).fetchRestaurants(),
        throwsA(isA<LocationMapException>()),
      );
    }
  });

  test('Network failures and timeout become actionable errors', () async {
    final broken = FakeMapRequest((_) async => throw StateError('Offline'));
    await expectLater(
      LocationMapService(broken).fetchRestaurants(),
      throwsA(isA<LocationMapException>()),
    );
    final pending = Completer<dynamic>();
    final slow = FakeMapRequest((_) => pending.future);
    await expectLater(
      LocationMapService(
        slow,
        timeout: const Duration(milliseconds: 5),
      ).fetchRestaurants(),
      throwsA(
        isA<LocationMapException>().having(
          (error) => error.message,
          'message',
          contains('terlalu lama'),
        ),
      ),
    );
    pending.complete({'restaurants': []});
  });

  test('Navigation reuses the verified backend directions URL', () async {
    Uri? launched;
    final service = ExternalNavigationService(
      launcher: (uri) async {
        launched = uri;
        return true;
      },
    );
    final restaurant = RestaurantLocation.fromJson(restaurantJson());
    expect(await service.openDirections(restaurant), isTrue);
    expect(launched, restaurant.directionsUrl);
  });

  test('Missing/unsafe directions URL falls back to valid coordinates', () {
    for (final url in [
      null,
      'javascript:alert(1)',
      'https://unknown.example/',
    ]) {
      final restaurant = RestaurantLocation.fromJson(
        restaurantJson({'lat': 0, 'lng': 0, 'directions_url': url}),
      );
      final uri = ExternalNavigationService().directionsFor(restaurant);
      expect(uri.host, 'www.google.com');
      expect(uri.queryParameters['destination'], '0.0,0.0');
      expect(uri.queryParameters['api'], '1');
      expect(uri.queryParameters.containsKey('origin'), isFalse);
    }
  });

  test('Launcher false and exceptions are handled', () async {
    final restaurant = RestaurantLocation.fromJson(restaurantJson());
    expect(
      await ExternalNavigationService(
        launcher: (_) async => false,
      ).openDirections(restaurant),
      isFalse,
    );
    expect(
      await ExternalNavigationService(
        launcher: (_) async => throw StateError('No handler'),
      ).openDirections(restaurant),
      isFalse,
    );
  });
}
