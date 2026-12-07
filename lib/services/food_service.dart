import 'dart:convert';

import 'package:pbp_django_auth/pbp_django_auth.dart';

import '../config.dart';
import '../models/restaurant.dart';
import '../models/box.dart';

class FoodService {
  /// Active boxes from the existing Food API, joined by restaurant_id.
  /// Fail explicitly on an invalid catalogue rather than inventing zero prices.
  static Future<List<Box>> fetchBoxes(
    CookieRequest request, {
    int? restaurantId,
    Duration timeout = const Duration(seconds: 15),
  }) async {
    final uri = Uri.parse('$baseUrl/food/api/boxes/').replace(
      queryParameters: restaurantId == null
          ? null
          : {'restaurant_id': '$restaurantId'},
    );
    final response = await request.get(uri.toString()).timeout(timeout);
    if (response is! Map || response['surprise_boxes'] is! List) {
      throw const FormatException('Respons paket makanan tidak valid.');
    }
    final result = <Box>[];
    final ids = <int>{};
    for (final row in response['surprise_boxes'] as List) {
      if (row is! Map<String, dynamic>) {
        throw const FormatException('Data paket makanan tidak valid.');
      }
      final box = Box.fromJson(row);
      if (box.id <= 0 ||
          box.restaurantId == null ||
          box.restaurantId! <= 0 ||
          box.namaPaket.trim().isEmpty ||
          box.stok < 0 ||
          !box.hargaDiskon.isFinite ||
          box.hargaDiskon < 0 ||
          !box.hargaNormal.isFinite ||
          box.hargaNormal < 0 ||
          !ids.add(box.id)) {
        throw const FormatException('Data paket makanan tidak valid.');
      }
      // Also enforce the ID locally if the server ignores the query parameter.
      if (restaurantId == null || box.restaurantId == restaurantId) {
        result.add(box);
      }
    }
    return List.unmodifiable(result);
  }

  static Future<List<Restaurant>> fetchRestaurants(
    CookieRequest request, {
    String? query,
    String? sort,
  }) async {
    final params = <String, String>{};
    if (query != null && query.trim().isNotEmpty) {
      params['q'] = query.trim();
    }
    if (sort != null && sort.trim().isNotEmpty) {
      params['sort'] = sort.trim();
    }
    final uri = Uri.parse(
      '$baseUrl/food/api/restaurants/',
    ).replace(queryParameters: params.isEmpty ? null : params);
    final response = await request.get(uri.toString());
    if (response is Map && response['restaurants'] is List) {
      return (response['restaurants'] as List)
          .whereType<Map<String, dynamic>>()
          .map(Restaurant.fromJson)
          .toList();
    }
    throw Exception(errorMessage(response));
  }

  static Future<Restaurant> fetchRestaurantDetail(
    CookieRequest request,
    int restaurantId,
  ) async {
    final response = await request.get(
      '$baseUrl/food/api/restaurants/$restaurantId/',
    );
    if (response is Map && response['restaurant'] is Map<String, dynamic>) {
      return Restaurant.fromJson(
        response['restaurant'] as Map<String, dynamic>,
      );
    }
    throw Exception(errorMessage(response));
  }

  static Future<List<Restaurant>> fetchMyRestaurants(
    CookieRequest request,
  ) async {
    final response = await request.get('$baseUrl/food/api/my-restaurants/');
    if (response is Map && response['restaurants'] is List) {
      return (response['restaurants'] as List)
          .whereType<Map<String, dynamic>>()
          .map(Restaurant.fromJson)
          .toList();
    }
    throw Exception(errorMessage(response));
  }

  static Map<String, dynamic> _asMap(dynamic response) {
    if (response is Map) {
      return Map<String, dynamic>.from(response);
    }
    return {'status': false, 'error': errorMessage(response)};
  }

  static Future<Map<String, dynamic>> createRestaurant(
    CookieRequest request,
    Map<String, dynamic> payload,
  ) async {
    final response = await request.postJson(
      '$baseUrl/food/api/restaurants/create/',
      jsonEncode(payload),
    );
    return _asMap(response);
  }

  static Future<Map<String, dynamic>> editRestaurant(
    CookieRequest request,
    int restaurantId,
    Map<String, dynamic> payload,
  ) async {
    final response = await request.postJson(
      '$baseUrl/food/api/restaurants/$restaurantId/edit/',
      jsonEncode(payload),
    );
    return _asMap(response);
  }

  static Future<Map<String, dynamic>> deleteRestaurant(
    CookieRequest request,
    int restaurantId,
  ) async {
    final response = await request.postJson(
      '$baseUrl/food/api/restaurants/$restaurantId/delete/',
      jsonEncode({}),
    );
    return _asMap(response);
  }

  static Future<Map<String, dynamic>> createSurpriseBox(
    CookieRequest request,
    int restaurantId,
    Map<String, dynamic> payload,
  ) async {
    final response = await request.postJson(
      '$baseUrl/food/api/restaurants/$restaurantId/boxes/create/',
      jsonEncode(payload),
    );
    return _asMap(response);
  }

  static Future<Map<String, dynamic>> editSurpriseBox(
    CookieRequest request,
    int boxId,
    Map<String, dynamic> payload,
  ) async {
    final response = await request.postJson(
      '$baseUrl/food/api/boxes/$boxId/edit/',
      jsonEncode(payload),
    );
    return _asMap(response);
  }

  static Future<Map<String, dynamic>> deleteSurpriseBox(
    CookieRequest request,
    int boxId,
  ) async {
    final response = await request.postJson(
      '$baseUrl/food/api/boxes/$boxId/delete/',
      jsonEncode({}),
    );
    return _asMap(response);
  }
}
