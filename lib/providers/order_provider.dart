import 'dart:collection';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';

import '../config.dart';
import '../models/order.dart';

/// Hasil satu aksi pesanan (batalkan, terima, tolak, selesaikan).
class ActionResult {
  final bool success;
  final String message;

  const ActionResult(this.success, this.message);
}

/// State pesanan yang dibagikan ke halaman daftar, detail, dan checkout,
/// sehingga ketiganya selalu menampilkan data yang sama.
class OrderProvider extends ChangeNotifier {
  List<Order> _orders = [];
  bool _loading = false;
  bool _hasFetched = false;
  String? _error;
  int _generation = 0;
  final Set<int> _busy = {};

  UnmodifiableListView<Order> get orders => UnmodifiableListView(_orders);
  bool get loading => _loading;
  bool get hasFetched => _hasFetched;
  String? get error => _error;

  bool isBusy(int id) => _busy.contains(id);

  Order? byId(int id) {
    for (final order in _orders) {
      if (order.id == id) return order;
    }
    return null;
  }

  Future<void> fetch(CookieRequest request) async {
    if (_loading) return;
    final generation = _generation;
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final response = await request.get('$baseUrl/api/order/orders/');
      if (generation != _generation) return;
      if (response is! List) {
        throw const FormatException('Respons pesanan tidak valid.');
      }
      _orders = response
          .map((json) => Order.fromJson(Map<String, dynamic>.from(json as Map)))
          .toList();
    } catch (_) {
      if (generation != _generation) return;
      _error = 'Gagal memuat pesanan.';
    } finally {
      if (generation == _generation) {
        _loading = false;
        _hasFetched = true;
        notifyListeners();
      }
    }
  }

  /// Menambah pesanan baru atau memperbarui yang sudah ada.
  void upsert(Order order) {
    _replace(order);
    notifyListeners();
  }

  /// Menjalankan aksi pesanan ke server dan memperbarui status lokal
  /// kalau berhasil. Tidak pernah melempar exception.
  Future<ActionResult> perform(
    CookieRequest request,
    Order order,
    String action, {
    Map<String, dynamic>? body,
  }) async {
    if (_busy.contains(order.id)) {
      return const ActionResult(false, 'Aksi sebelumnya masih diproses.');
    }
    final generation = _generation;
    final previous = byId(order.id) ?? order;
    final optimistic = _optimisticStatus[action];
    _busy.add(order.id);
    // Optimistic UI: status langsung berubah di layar sebelum server menjawab.
    if (optimistic != null) _replace(previous.copyWith(status: optimistic));
    notifyListeners();
    try {
      final response = await request.postJson(
        '$baseUrl/api/order/orders/${order.id}/$action/',
        jsonEncode(body ?? {}),
      );
      if (generation != _generation) {
        return const ActionResult(false, 'Sesi berakhir.');
      }
      if (response is! Map || response['status'] == null) {
        if (optimistic != null) _replace(previous);
        return ActionResult(false, _failure(errorMessage(response), optimistic != null));
      }
      // Status dari server selalu menang atas tebakan optimistic.
      _replace(previous.copyWith(status: response['status'].toString()));
      return ActionResult(true, (response['message'] ?? 'Berhasil.').toString());
    } catch (_) {
      if (generation == _generation && optimistic != null) _replace(previous);
      return ActionResult(
        false,
        _failure('Tidak dapat terhubung ke server. Coba lagi.', optimistic != null),
      );
    } finally {
      if (generation == _generation) {
        _busy.remove(order.id);
        notifyListeners();
      }
    }
  }

  /// Aksi yang hasilnya hampir pasti, jadi layar boleh berubah lebih dulu.
  /// 'complete' sengaja tidak ada di sini karena server harus memeriksa
  /// kode pickup dulu; menandai selesai sebelum itu bisa menyesatkan.
  static const Map<String, String> _optimisticStatus = {
    'cancel': 'cancelled',
    'confirm': 'confirmed',
    'reject': 'cancelled',
  };

  String _failure(String message, bool rolledBack) {
    return rolledBack ? '$message Perubahan dibatalkan.' : message;
  }

  /// Mengosongkan semua state, dipanggil saat logout supaya data pengguna
  /// sebelumnya tidak terlihat oleh pengguna berikutnya.
  void clear() {
    _generation++;
    _orders = [];
    _loading = false;
    _hasFetched = false;
    _error = null;
    _busy.clear();
    notifyListeners();
  }

  void _replace(Order order) {
    final index = _orders.indexWhere((o) => o.id == order.id);
    if (index >= 0) {
      _orders[index] = order;
    } else {
      _orders.insert(0, order);
    }
  }
}
