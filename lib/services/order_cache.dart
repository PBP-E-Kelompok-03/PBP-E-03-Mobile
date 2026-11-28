import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/order.dart';

/// Penyimpanan lokal daftar pesanan terakhir, supaya halaman Pesanan bisa
/// tampil langsung (dan tetap terisi saat offline) sementara data terbaru
/// diambil dari server.
abstract class OrderCache {
  /// Daftar pesanan milik [owner], atau null kalau belum ada / milik orang lain.
  Future<List<Order>?> load(String owner);

  Future<void> save(String owner, List<Order> orders);

  Future<void> clear();
}

class PrefsOrderCache implements OrderCache {
  static const _key = 'order_cache_v1';

  @override
  Future<List<Order>?> load(String owner) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw == null) return null;
      final data = jsonDecode(raw) as Map<String, dynamic>;
      // Cache hanya dipakai oleh pemiliknya, supaya akun lain di perangkat
      // yang sama tidak melihat pesanan orang lain.
      if (data['owner'] != owner) return null;
      return (data['orders'] as List)
          .map((json) => Order.fromJson(Map<String, dynamic>.from(json as Map)))
          .toList();
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> save(String owner, List<Order> orders) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _key,
        jsonEncode({'owner': owner, 'orders': orders.map((o) => o.toJson()).toList()}),
      );
    } catch (_) {
      // Gagal menyimpan cache tidak boleh mengganggu aplikasi.
    }
  }

  @override
  Future<void> clear() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_key);
    } catch (_) {}
  }
}
