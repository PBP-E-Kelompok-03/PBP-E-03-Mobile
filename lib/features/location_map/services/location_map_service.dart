import 'dart:async';

import 'package:pbp_django_auth/pbp_django_auth.dart';

import '../../../config.dart';
import '../models/restaurant_location.dart';

class LocationMapResult {
  const LocationMapResult(this.restaurants, {this.skippedCount = 0});

  final List<RestaurantLocation> restaurants;
  final int skippedCount;
}

class LocationMapException implements Exception {
  const LocationMapException(this.message);
  final String message;
}

class LocationMapService {
  LocationMapService(
    this.request, {
    String apiBaseUrl = baseUrl,
    this.timeout = const Duration(seconds: 15),
  }) : endpoint = Uri.parse(apiBaseUrl).resolve('/map/restaurants/');

  final CookieRequest request;
  final Uri endpoint;
  final Duration timeout;

  Future<LocationMapResult> fetchRestaurants() async {
    try {
      // CookieRequest.get already decodes JSON and reuses the app's session.
      final response = await request.get(endpoint.toString()).timeout(timeout);
      if (response is! Map || response['restaurants'] is! List) {
        throw const FormatException('Missing restaurants array.');
      }
      final restaurants = <RestaurantLocation>[];
      final ids = <int>{};
      var skipped = 0;
      for (final row in response['restaurants'] as List) {
        if (row is! Map<String, dynamic>) {
          skipped++;
          continue;
        }
        try {
          final restaurant = RestaurantLocation.fromJson(row);
          if (ids.add(restaurant.id)) {
            restaurants.add(restaurant);
          } else {
            skipped++;
          }
        } on FormatException {
          skipped++;
        }
      }
      return LocationMapResult(
        List.unmodifiable(restaurants),
        skippedCount: skipped,
      );
    } on TimeoutException {
      throw const LocationMapException(
        'Koneksi terlalu lama. Periksa internet lalu coba lagi.',
      );
    } on FormatException {
      throw const LocationMapException(
        'Respons restoran tidak valid. Silakan coba lagi.',
      );
    } catch (_) {
      throw const LocationMapException(
        'Restoran belum dapat dimuat. Periksa koneksi dan coba lagi.',
      );
    }
  }
}
