import 'package:latlong2/latlong.dart';

import '../models/restaurant_location.dart';

/// Great-circle distance in metres, without rounding before filtering.
const _geodesic = Distance(calculator: Haversine(), roundResult: false);

double restaurantDistanceKm(LatLng origin, RestaurantLocation restaurant) =>
    _geodesic(origin, LatLng(restaurant.latitude, restaurant.longitude)) / 1000;

class LocationMapFilters {
  const LocationMapFilters({
    this.query = '',
    this.radiusKm,
    this.maximumPrice,
    this.availableOnly = false,
  });

  static const radii = <int?>[null, 1, 3, 5, 10];
  static const prices = <int?>[null, 20000, 30000];
  final String query;
  final int? radiusKm;
  final int? maximumPrice;
  final bool availableOnly;

  int get optionCount =>
      (radiusKm == null ? 0 : 1) +
      (maximumPrice == null ? 0 : 1) +
      (availableOnly ? 1 : 0);
  bool get isActive => query.trim().isNotEmpty || optionCount > 0;
  bool radiusNeedsLocation(LatLng? origin) =>
      radiusKm != null && origin == null;

  LocationMapFilters withQuery(String value) => LocationMapFilters(
    query: value,
    radiusKm: radiusKm,
    maximumPrice: maximumPrice,
    availableOnly: availableOnly,
  );

  List<RestaurantLocation> apply(
    Iterable<RestaurantLocation> restaurants, {
    LatLng? origin,
  }) {
    final normalized = query.trim().toLowerCase();
    return restaurants.where((restaurant) {
      if (!restaurant.name.toLowerCase().contains(normalized)) return false;
      if (availableOnly && restaurant.isAvailable != true) return false;
      final price = restaurant.minimumPrice;
      if (maximumPrice != null && (price == null || price > maximumPrice!)) {
        return false;
      }
      // Without a fix radius is pending, never evaluated against a viewport.
      // The page explicitly announces this while keeping other filters usable.
      if (radiusKm != null && origin != null) {
        final metres = restaurantDistanceKm(origin, restaurant) * 1000;
        // Micrometre tolerance only for floating-point error at the boundary.
        if (metres > radiusKm! * 1000 + 0.000001) return false;
      }
      return true;
    }).toList();
  }
}
