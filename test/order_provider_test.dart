import 'dart:async';

import 'package:dibuang_sayang_mobile/models/order.dart';
import 'package:dibuang_sayang_mobile/providers/order_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';

class FakeRequest extends CookieRequest {
  dynamic getResponse;
  dynamic postResponse;
  Object? error;

  /// Kalau diisi, postJson menunggu sampai gate diselesaikan, sehingga test
  /// bisa memeriksa keadaan layar saat request masih berjalan.
  Completer<dynamic>? postGate;

  @override
  Future<dynamic> get(String url) async {
    if (error != null) throw error!;
    return getResponse;
  }

  @override
  Future<dynamic> postJson(String url, dynamic data) async {
    if (postGate != null) return postGate!.future;
    if (error != null) throw error!;
    return postResponse;
  }
}

Map<String, dynamic> orderJson(int id, {String status = 'pending'}) => {
      'id': id,
      'nama_paket': 'Paket $id',
      'restoran': 'Resto',
      'alamat': 'Jl. Contoh',
      'pembeli': 'budi',
      'jumlah': 2,
      'total': '30000.00',
      'status': status,
      'kode_pickup': 'ABC123',
      'kedaluwarsa_pada': '2026-12-01T10:00:00Z',
    };

void main() {
  late OrderProvider provider;
  late FakeRequest request;

  setUp(() {
    provider = OrderProvider();
    request = FakeRequest();
  });

  group('fetch', () {
    test('mengisi daftar pesanan dari respons list', () async {
      request.getResponse = [orderJson(1), orderJson(2)];
      await provider.fetch(request);
      expect(provider.orders.map((o) => o.id), [1, 2]);
      expect(provider.error, isNull);
      expect(provider.loading, isFalse);
      expect(provider.hasFetched, isTrue);
    });

    test('mengisi error saat jaringan gagal dan tetap menyimpan data lama', () async {
      request.getResponse = [orderJson(1)];
      await provider.fetch(request);
      request.error = Exception('offline');
      await provider.fetch(request);
      expect(provider.error, isNotNull);
      expect(provider.orders.length, 1);
      expect(provider.loading, isFalse);
    });

    test('menganggap respons bukan list sebagai error', () async {
      request.getResponse = {'detail': 'Data autentikasi tidak diberikan.'};
      await provider.fetch(request);
      expect(provider.error, isNotNull);
      expect(provider.orders, isEmpty);
    });
  });

  group('perform', () {
    test('memperbarui status lokal saat server berhasil', () async {
      request.getResponse = [orderJson(1)];
      await provider.fetch(request);
      request.postResponse = {'status': 'cancelled', 'message': 'Pesanan dibatalkan.'};

      final result = await provider.perform(request, provider.orders.first, 'cancel');

      expect(result.success, isTrue);
      expect(result.message, 'Pesanan dibatalkan.');
      expect(provider.byId(1)!.status, 'cancelled');
      expect(provider.isBusy(1), isFalse);
    });

    test('tidak mengubah status saat server menolak', () async {
      request.getResponse = [orderJson(1)];
      await provider.fetch(request);
      request.postResponse = {'error': 'Kode pickup salah.'};

      final result = await provider.perform(request, provider.orders.first, 'complete');

      expect(result.success, isFalse);
      expect(result.message, 'Kode pickup salah.');
      expect(provider.byId(1)!.status, 'pending');
    });

    test('mengembalikan pesan jaringan saat exception', () async {
      request.getResponse = [orderJson(1)];
      await provider.fetch(request);
      request.error = Exception('offline');

      final result = await provider.perform(request, provider.orders.first, 'cancel');

      expect(result.success, isFalse);
      expect(provider.byId(1)!.status, 'pending');
      expect(provider.isBusy(1), isFalse);
    });

    test('menyisipkan pesanan baru yang belum ada di daftar', () async {
      final order = Order.fromJson(orderJson(9));
      request.postResponse = {'status': 'confirmed', 'message': 'Diterima.'};

      await provider.perform(request, order, 'confirm');

      expect(provider.byId(9)!.status, 'confirmed');
    });
  });

  group('optimistic UI', () {
    Future<void> loadOne() async {
      request.getResponse = [orderJson(1)];
      await provider.fetch(request);
    }

    test('status berubah sebelum server menjawab, lalu mengikuti server', () async {
      await loadOne();
      final gate = Completer<dynamic>();
      request.postGate = gate;

      final future = provider.perform(request, provider.orders.first, 'cancel');
      await Future<void>.delayed(Duration.zero);
      expect(provider.byId(1)!.status, 'cancelled');
      expect(provider.isBusy(1), isTrue);

      gate.complete({'status': 'cancelled', 'message': 'Dibatalkan.'});
      final result = await future;
      expect(result.success, isTrue);
      expect(provider.byId(1)!.status, 'cancelled');
      expect(provider.isBusy(1), isFalse);
    });

    test('kembali ke status semula saat server menolak', () async {
      await loadOne();
      final gate = Completer<dynamic>();
      request.postGate = gate;

      final future = provider.perform(request, provider.orders.first, 'cancel');
      await Future<void>.delayed(Duration.zero);
      expect(provider.byId(1)!.status, 'cancelled');

      gate.complete({'error': 'Pesanan tidak bisa dibatalkan.'});
      final result = await future;
      expect(result.success, isFalse);
      expect(result.message, contains('Perubahan dibatalkan'));
      expect(provider.byId(1)!.status, 'pending');
    });

    test('kembali ke status semula saat jaringan gagal', () async {
      await loadOne();
      final gate = Completer<dynamic>();
      request.postGate = gate;

      final future = provider.perform(request, provider.orders.first, 'reject');
      await Future<void>.delayed(Duration.zero);
      expect(provider.byId(1)!.status, 'cancelled');

      gate.completeError(Exception('offline'));
      final result = await future;
      expect(result.success, isFalse);
      expect(provider.byId(1)!.status, 'pending');
    });

    test('complete tidak optimistic karena kode pickup harus diperiksa server', () async {
      await loadOne();
      final gate = Completer<dynamic>();
      request.postGate = gate;

      final future = provider.perform(request, provider.orders.first, 'complete');
      await Future<void>.delayed(Duration.zero);
      expect(provider.byId(1)!.status, 'pending');

      gate.complete({'status': 'completed', 'message': 'Selesai.'});
      await future;
      expect(provider.byId(1)!.status, 'completed');
    });

    test('hasil yang datang setelah clear tidak mengisi ulang daftar', () async {
      await loadOne();
      final gate = Completer<dynamic>();
      request.postGate = gate;

      final future = provider.perform(request, provider.orders.first, 'cancel');
      await Future<void>.delayed(Duration.zero);
      provider.clear();
      gate.complete({'status': 'cancelled', 'message': 'Dibatalkan.'});
      final result = await future;

      expect(result.success, isFalse);
      expect(provider.orders, isEmpty);
    });
  });

  group('upsert dan clear', () {
    test('upsert menambah di awal dan memperbarui yang sama', () {
      provider.upsert(Order.fromJson(orderJson(1)));
      provider.upsert(Order.fromJson(orderJson(2)));
      provider.upsert(Order.fromJson(orderJson(1, status: 'completed')));
      expect(provider.orders.map((o) => o.id), [2, 1]);
      expect(provider.byId(1)!.status, 'completed');
    });

    test('clear mengosongkan state dan mengabaikan fetch yang masih berjalan', () async {
      request.getResponse = [orderJson(1)];
      final pending = provider.fetch(request);
      provider.clear();
      await pending;
      expect(provider.orders, isEmpty);
      expect(provider.hasFetched, isFalse);
      expect(provider.loading, isFalse);
    });
  });
}
