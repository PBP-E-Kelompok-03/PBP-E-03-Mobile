import 'dart:convert';

import 'package:pbp_django_auth/pbp_django_auth.dart';

import '../config.dart';
import '../models/restaurant.dart';

class FoodService {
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
    final uri = Uri.parse('$baseUrl/food/api/restaurants/').replace(
      queryParameters: params.isEmpty ? null : params,
    );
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
    final response =
        await request.get('$baseUrl/food/api/restaurants/$restaurantId/');
    if (response is Map && response['restaurant'] is Map<String, dynamic>) {
      return Restaurant.fromJson(
          response['restaurant'] as Map<String, dynamic>);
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
