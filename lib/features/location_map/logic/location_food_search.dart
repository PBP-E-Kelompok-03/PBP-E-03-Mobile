import 'package:latlong2/latlong.dart';

import '../../../models/box.dart';
import '../models/restaurant_location.dart';
import 'location_map_filters.dart';

class RestaurantSearchMatch {
  const RestaurantSearchMatch({
    required this.restaurant,
    this.boxes = const [],
    this.nameMatches = false,
  });

  final RestaurantLocation restaurant;
  final List<Box> boxes;
  final bool nameMatches;
}

/// An ID-based index of one loaded Food catalogue. Never joins on display names.
class LocationFoodIndex {
  LocationFoodIndex(Iterable<Box> boxes) {
    for (final box in boxes) {
      final id = box.restaurantId;
      if (id != null && id > 0) {
        (_byRestaurant[id] ??= []).add(box);
      }
    }
  }

  final _byRestaurant = <int, List<Box>>{};

  List<Box> boxesFor(int restaurantId) =>
      List.unmodifiable(_byRestaurant[restaurantId] ?? const <Box>[]);

  bool get hasUnknownPickup => _byRestaurant.values
      .expand((boxes) => boxes)
      .any((box) => !box.pickupWindowKnown);

  static List<RestaurantSearchMatch> search(
    Iterable<RestaurantLocation> restaurants,
    LocationMapFilters filters, {
    LocationFoodIndex? food,
    LatLng? origin,
    required DateTime now,
  }) {
    final query = filters.query.trim().toLowerCase();
    // Radius has exactly the same pending-location and inclusive-boundary rules.
    final nearby = LocationMapFilters(
      radiusKm: filters.radiusKm,
    ).apply(restaurants, origin: origin);
    final result = <RestaurantSearchMatch>[];
    for (final restaurant in nearby) {
      final nameMatches = restaurant.name.toLowerCase().contains(query);
      if (query.isEmpty || food == null) {
        // Preserve restaurant search when Food fails. No food match is claimed.
        if (filters.apply([restaurant], origin: origin).isNotEmpty) {
          result.add(
            RestaurantSearchMatch(
              restaurant: restaurant,
              nameMatches: query.isNotEmpty && nameMatches,
            ),
          );
        }
        continue;
      }
      final matches = food.boxesFor(restaurant.id).where((box) {
        if (!nameMatches && !box.namaPaket.toLowerCase().contains(query)) {
          return false;
        }
        if (filters.maximumPrice != null &&
            (!box.hargaDiskon.isFinite ||
                box.hargaDiskon < 0 ||
                box.hargaDiskon > filters.maximumPrice!)) {
          return false;
        }
        // The stock and pickup window must belong to THIS matching box.
        // The map API's authoritative restaurant status remains a guard.
        return !filters.availableOnly ||
            (restaurant.isAvailable == true && box.isAvailableAt(now) == true);
      }).toList();
      final nameOnly =
          nameMatches && filters.maximumPrice == null && !filters.availableOnly;
      if (nameOnly || matches.isNotEmpty) {
        result.add(
          RestaurantSearchMatch(
            restaurant: restaurant,
            boxes: List.unmodifiable(matches),
            nameMatches: nameMatches,
          ),
        );
      }
    }
    return result;
  }
}
