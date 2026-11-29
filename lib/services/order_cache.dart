import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/order.dart';

/// Menyimpan daftar pesanan terakhir di HP (shared_preferences), supaya
/// halaman Pesanan langsung terisi sementara data terbaru diambil dari server.
class OrderCache {
  static const _key = 'order_cache_v1';

  /// Pesanan milik [owner], atau null kalau belum ada / milik akun lain.
  Future<List<Order>?> load(String owner) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw == null) return null;
      final data = jsonDecode(raw) as Map<String, dynamic>;
      // Hanya pemilik yang boleh membaca, supaya akun lain di HP yang sama
      // tidak melihat pesanan orang lain.
      if (data['owner'] != owner) return null;
      return (data['orders'] as List)
          .map((json) => Order.fromJson(Map<String, dynamic>.from(json as Map)))
          .toList();
    } catch (_) {
      return null;
    }
  }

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

  Future<void> clear() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_key);
    } catch (_) {}
  }
}
