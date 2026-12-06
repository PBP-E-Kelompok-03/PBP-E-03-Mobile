import 'dart:convert';

import 'package:flutter/painting.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';

Map<String, dynamic> restaurantJson([
  Map<String, dynamic> overrides = const {},
]) => {
  'id': 1,
  'nama': 'Warung Margonda',
  'alamat': 'Jl. Margonda No. 1',
  'lat': -6.36,
  'lng': 106.83,
  'available_stock': 3,
  'has_stock': true,
  'is_available': true,
  'stock_status': 'available',
  'min_discount_price': '15000.00',
  'image_url': '/static/map/restaurant-placeholder.svg',
  'directions_url':
      'https://www.google.com/maps/dir/?api=1&destination=-6.36%2C106.83&dir_action=navigate',
  ...overrides,
};

class FakeMapRequest extends CookieRequest {
  FakeMapRequest(this.respond);
  final Future<dynamic> Function(String url) respond;
  final requestedUrls = <String>[];

  @override
  Future<dynamic> get(String url) async {
    requestedUrls.add(url);
    return respond(url);
  }
}

/// A real TileProvider with in-memory pixels: no HTTP or platform cache.
class MemoryTileProvider extends TileProvider {
  final _image = MemoryImage(
    base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAACklEQVR4nGMAAQAABQABDQottAAAAABJRU5ErkJggg==',
    ),
  );

  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) =>
      _image;
}
