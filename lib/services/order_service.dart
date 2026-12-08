import 'dart:convert';

import 'package:pbp_django_auth/pbp_django_auth.dart';

import '../config.dart';

/// Semua panggilan API pesanan. Mengembalikan JSON mentah dari server;
/// pemetaan ke model dan penanganan error dilakukan pemanggilnya.
class OrderService {
  static Future<dynamic> fetchBoxes(CookieRequest request) {
    return request.get('$baseUrl/api/order/boxes/');
  }

  static Future<dynamic> fetchOrders(CookieRequest request) {
    return request.get('$baseUrl/api/order/orders/');
  }

  static Future<dynamic> createOrder(CookieRequest request, {required int boxId, required int jumlah}) {
    return request.postJson(
      '$baseUrl/api/order/orders/',
      jsonEncode({'box_id': boxId, 'jumlah': jumlah}),
    );
  }

  /// [action]: cancel, confirm, reject, complete, ubah, atau hapus.
  static Future<dynamic> performAction(
    CookieRequest request,
    int orderId,
    String action, {
    Map<String, dynamic>? body,
  }) {
    return request.postJson(
      '$baseUrl/api/order/orders/$orderId/$action/',
      jsonEncode(body ?? {}),
    );
  }
}
