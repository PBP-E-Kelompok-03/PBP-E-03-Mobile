import 'package:dibuang_sayang_mobile/features/location_map/logic/location_food_search.dart';
import 'package:dibuang_sayang_mobile/features/location_map/logic/location_map_filters.dart';
import 'package:dibuang_sayang_mobile/features/location_map/models/restaurant_location.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';

import 'location_map_fixtures.dart';
import 'location_map_food_fixtures.dart';

void main() {
  final now = DateTime.utc(2026, 12, 7, 5);
  final restaurants = [
    RestaurantLocation.fromJson(restaurantJson()),
    RestaurantLocation.fromJson(
      restaurantJson({
        'id': 2,
        'nama': 'Dapur Bento',
        'lat': -6.38,
        'lng': 106.86,
      }),
    ),
  ];
  List<RestaurantSearchMatch> search(
    LocationMapFilters filters, {
    LocationFoodIndex? food,
    LatLng? origin,
  }) => LocationFoodIndex.search(
    restaurants,
    filters,
    food: food,
    origin: origin,
    now: now,
  );

  test('Restaurant names remain searchable without a food catalogue', () {
    expect(
      search(
        const LocationMapFilters(query: ' MARGONDA '),
      ).single.restaurant.id,
      1,
    );
    expect(search(const LocationMapFilters(query: 'Nasi')), isEmpty);
  });

  test(
    'Food joins only by restaurant ID, ignoring conflicting display names',
    () {
      final food = LocationFoodIndex([
        foodBox(restaurantId: 2),
        foodBox(id: 12, restaurantId: 999),
      ]);
      final results = search(
        const LocationMapFilters(query: ' NASI '),
        food: food,
      );
      expect(results.map((r) => r.restaurant.id), [2]);
      expect(results.single.boxes.map((b) => b.id), [11]);
    },
  );

  test('Restaurant-name search works even if a restaurant has no boxes', () {
    final results = search(
      const LocationMapFilters(query: 'Margonda'),
      food: LocationFoodIndex([]),
    );
    expect(results.single.nameMatches, isTrue);
    expect(results.single.boxes, isEmpty);
  });

  test(
    'No food match gives no restaurant results; empty query preserves 2B',
    () {
      final food = LocationFoodIndex([foodBox()]);
      expect(
        search(const LocationMapFilters(query: 'Roti'), food: food),
        isEmpty,
      );
      expect(search(const LocationMapFilters(), food: food), hasLength(2));
    },
  );

  test('A cheap different box cannot qualify an expensive matching food', () {
    final food = LocationFoodIndex([
      foodBox(name: 'Nasi Murah', price: 10000),
      foodBox(id: 12, name: 'Sushi Premium', price: 45000),
    ]);
    expect(
      search(
        const LocationMapFilters(query: 'sushi', maximumPrice: 20000),
        food: food,
      ),
      isEmpty,
    );
  });

  test(
    'Stock from a different box cannot qualify a sold-out matching food',
    () {
      final food = LocationFoodIndex([
        foodBox(name: 'Nasi', stock: 2),
        foodBox(id: 12, name: 'Sushi', stock: 0),
      ]);
      expect(
        search(
          const LocationMapFilters(query: 'sushi', availableOnly: true),
          food: food,
        ),
        isEmpty,
      );
      expect(
        search(const LocationMapFilters(query: 'sushi'), food: food),
        hasLength(1),
      );
    },
  );

  test('Price and availability cannot be combined across two matching boxes', () {
    final food = LocationFoodIndex([
      foodBox(name: 'Nasi murah', price: 10000, stock: 0),
      foodBox(id: 12, name: 'Nasi premium', price: 45000, stock: 2),
    ]);
    expect(
      search(
        const LocationMapFilters(
          query: 'nasi',
          maximumPrice: 20000,
          availableOnly: true,
        ),
        food: food,
      ),
      isEmpty,
    );
    // A restaurant-name match uses the same per-box check when constraints apply.
    expect(
      search(
        const LocationMapFilters(
          query: 'margonda',
          maximumPrice: 20000,
          availableOnly: true,
        ),
        food: food,
      ),
      isEmpty,
    );
  });

  test('Stock outside the pickup window is not available now', () {
    final food = LocationFoodIndex([
      foodBox(overrides: {'pickup_start': '2026-12-07T05:00:01Z'}),
    ]);
    expect(
      search(
        const LocationMapFilters(query: 'nasi', availableOnly: true),
        food: food,
      ),
      isEmpty,
    );
    expect(
      search(const LocationMapFilters(query: 'nasi'), food: food),
      hasLength(1),
    );
  });

  test('Missing or invalid pickup fields are unknown, not available', () {
    for (final overrides in [
      {'pickup_start': 'invalid'},
      {'pickup_start': '2026-12-07T05:00:00'}, // No timezone.
      {
        'pickup_start': '2026-12-08T00:00:00Z',
        'pickup_end': '2026-12-07T00:00:00Z',
      },
    ]) {
      final box = foodBox(overrides: overrides);
      expect(box.pickupWindowKnown, isFalse);
      expect(box.isAvailableAt(now), isNull);
      expect(
        search(
          const LocationMapFilters(query: 'nasi', availableOnly: true),
          food: LocationFoodIndex([box]),
        ),
        isEmpty,
      );
    }
  });

  test('Explicit nulls are unrestricted; pickup boundaries are inclusive', () {
    expect(foodBox().isAvailableAt(now), isTrue);
    final box = foodBox(
      overrides: {
        'pickup_start': '2026-12-07T12:00:00+07:00',
        'pickup_end': '2026-12-07T05:00:00Z',
      },
    );
    expect(box.isAvailableAt(now), isTrue);
    expect(
      box.isAvailableAt(now.add(const Duration(microseconds: 1))),
      isFalse,
    );
    expect(
      box.isAvailableAt(now.subtract(const Duration(microseconds: 1))),
      isFalse,
    );
  });

  for (final price in [0, 20000, 30000]) {
    test('Food price $price is accepted on the exact cap', () {
      expect(
        search(
          LocationMapFilters(query: 'nasi', maximumPrice: price),
          food: LocationFoodIndex([foodBox(price: price)]),
        ),
        hasLength(1),
      );
      expect(
        search(
          LocationMapFilters(query: 'nasi', maximumPrice: price),
          food: LocationFoodIndex([foodBox(price: price + 0.01)]),
        ),
        isEmpty,
      );
    });
  }

  test(
    'Keyword radius price and availability combine on a single matching box',
    () {
      final food = LocationFoodIndex([
        foodBox(),
        foodBox(id: 12, restaurantId: 2),
        foodBox(id: 13, price: 45000),
      ]);
      final results = search(
        const LocationMapFilters(
          query: 'nasi',
          radiusKm: 1,
          maximumPrice: 20000,
          availableOnly: true,
        ),
        food: food,
        origin: const LatLng(-6.36, 106.83),
      );
      expect(results.single.restaurant.id, 1);
      expect(results.single.boxes.map((b) => b.id), [11]);
    },
  );

  test(
    'Restaurant is_available remains authoritative even when a box has stock',
    () {
      final results = LocationFoodIndex.search(
        [
          RestaurantLocation.fromJson(
            restaurantJson({'is_available': false, 'has_stock': true}),
          ),
        ],
        const LocationMapFilters(query: 'nasi', availableOnly: true),
        food: LocationFoodIndex([foodBox()]),
        now: now,
      );
      expect(results, isEmpty);
    },
  );

  test('A pending radius never uses the viewport as user origin', () {
    expect(
      search(
        const LocationMapFilters(query: 'nasi', radiusKm: 1),
        food: LocationFoodIndex([foodBox(restaurantId: 2)]),
      ),
      hasLength(1),
    );
  });
}
