import 'dart:math' as math;

import 'package:dibuang_sayang_mobile/features/location_map/logic/location_map_filters.dart';
import 'package:dibuang_sayang_mobile/features/location_map/logic/location_map_format.dart';
import 'package:dibuang_sayang_mobile/features/location_map/models/restaurant_location.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';

import 'location_map_fixtures.dart';

RestaurantLocation atKm(double km, [Map<String, dynamic> values = const {}]) =>
    RestaurantLocation.fromJson(
      restaurantJson({
        'lat': 0,
        'lng': km * 1000 / earthRadius * 180 / math.pi,
        ...values,
      }),
    );

void main() {
  const origin = LatLng(0, 0);

  test(
    'Distance uses unrounded geographic metres and handles the date line',
    () {
      expect(restaurantDistanceKm(origin, atKm(1)), closeTo(1, 1e-10));
      final across = RestaurantLocation.fromJson(
        restaurantJson({'lat': 0, 'lng': -179.999}),
      );
      expect(
        restaurantDistanceKm(const LatLng(0, 179.999), across),
        inInclusiveRange(0.22, 0.23),
      );
      expect(restaurantDistanceKm(origin, atKm(0)), 0);
    },
  );

  for (final radius in [1, 3, 5, 10]) {
    test(
      'Radius $radius km includes its boundary and excludes 1 cm outside',
      () {
        final rows = [
          atKm(radius - .1, {'id': 1}),
          atKm(radius.toDouble(), {'id': 2}),
          atKm(radius + .00001, {'id': 3}),
        ];
        expect(
          LocationMapFilters(
            radiusKm: radius,
          ).apply(rows, origin: origin).map((r) => r.id),
          [1, 2],
        );
      },
    );
  }

  test(
    'Missing user position leaves radius explicitly pending, not based on zero',
    () {
      const filters = LocationMapFilters(radiusKm: 1, maximumPrice: 20000);
      final rows = [
        atKm(100),
        atKm(0, {'id': 2, 'min_discount_price': 30000}),
      ];
      expect(filters.radiusNeedsLocation(null), isTrue);
      expect(filters.apply(rows).map((r) => r.id), [1]);
      expect(filters.apply(rows, origin: origin), isEmpty);
      expect(filters.radiusNeedsLocation(origin), isFalse);
    },
  );

  for (final limit in [20000, 30000]) {
    test(
      'Price $limit keeps free/exact limit but excludes null and above limit',
      () {
        final rows = [
          atKm(0, {'id': 1, 'min_discount_price': null}),
          atKm(0, {'id': 2, 'min_discount_price': 0}),
          atKm(0, {'id': 3, 'min_discount_price': '$limit.00'}),
          atKm(0, {'id': 4, 'min_discount_price': limit + .01}),
        ];
        expect(
          LocationMapFilters(maximumPrice: limit).apply(rows).map((r) => r.id),
          [2, 3],
        );
        expect(const LocationMapFilters().apply(rows), hasLength(4));
      },
    );
  }

  test(
    'Available now follows is_available even with stock or conflicting status',
    () {
      final rows = [
        atKm(0, {
          'id': 1,
          'has_stock': true,
          'is_available': false,
          'stock_status': 'unavailable',
        }),
        atKm(0, {
          'id': 2,
          'has_stock': true,
          'is_available': false,
          'stock_status': 'available',
        }),
        atKm(0, {'id': 3, 'has_stock': false, 'is_available': true}),
        atKm(0, {'id': 4, 'is_available': null}),
      ];
      expect(
        const LocationMapFilters(
          availableOnly: true,
        ).apply(rows).map((r) => r.id),
        [3],
      );
      expect(rows[0].availabilityLabel, 'Di luar waktu pickup');
      expect(rows[1].availableNow, isFalse);
      expect(rows[1].availabilityLabel, 'Belum tersedia untuk pickup');
      expect(rows[3].availabilityLabel, 'Ketersediaan belum diketahui');
    },
  );

  test(
    'Search, radius, minimum price, availability compose on a single dataset',
    () {
      final rows = [
        atKm(.5, {'id': 1, 'nama': 'Bento Satu', 'min_discount_price': 20000}),
        atKm(2, {'id': 2, 'nama': 'Bento Jauh', 'min_discount_price': 0}),
        atKm(.8, {'id': 3, 'nama': 'BENTO Gratis', 'min_discount_price': 0}),
        atKm(.7, {'id': 4, 'nama': 'Bento Nanti', 'is_available': false}),
        atKm(.8, {'id': 5, 'nama': 'Roti'}),
        atKm(.8, {
          'id': 6,
          'nama': 'Bento Tanpa Harga',
          'min_discount_price': null,
        }),
        atKm(.8, {'id': 7, 'nama': 'Bento Mahal', 'min_discount_price': 30000}),
      ];
      const filters = LocationMapFilters(
        query: ' BENTO ',
        radiusKm: 1,
        maximumPrice: 20000,
        availableOnly: true,
      );
      expect(filters.apply(rows, origin: origin).map((r) => r.id), [1, 3]);
      expect(filters.optionCount, 3);
      expect(
        filters.withQuery('Roti').apply(rows, origin: origin).single.id,
        5,
      );
      expect(
        const LocationMapFilters().apply(rows, origin: origin),
        hasLength(7),
      );
      expect(rows, hasLength(7));
    },
  );

  test(
    'Indonesian currency and distance formatting preserve valid zero values',
    () {
      expect(mapRupiah(0), 'Rp0');
      expect(mapRupiah(20000), 'Rp20.000');
      expect(mapRupiah(30000), 'Rp30.000');
      expect(mapDistance(1.25), '1,25 km');
    },
  );
}
