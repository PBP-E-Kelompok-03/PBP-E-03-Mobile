import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../config.dart';
import '../models/box.dart';
import '../services/food_service.dart';
import 'checkout.dart';

/// Existing checkout entry, optionally scoped to a verified Food restaurant ID.
class BoxListPage extends StatefulWidget {
  const BoxListPage({super.key, this.restaurantId, this.initialBoxes});

  final int? restaurantId;

  /// Reuse the map's catalogue on entry; explicit retry fetches fresh data.
  final List<Box>? initialBoxes;

  @override
  State<BoxListPage> createState() => _BoxListPageState();
}

class _BoxListPageState extends State<BoxListPage> {
  Future<List<Box>>? _future;
  bool _openingCheckout = false;
  String? _restaurantName;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _future ??= _fetchBoxes(useInitial: true);
  }

  Future<List<Box>> _fetchBoxes({bool useInitial = false}) async {
    final request = context.read<CookieRequest>();
    final restaurantId = widget.restaurantId;
    try {
      if (restaurantId == null) {
        final response = await request.get('$baseUrl/api/order/boxes/');
        return (response as List).map((json) => Box.fromJson(json)).toList();
      }
      // The local backend has a list endpoint, but no Food detail JSON route.
      final restaurants = await FoodService.fetchRestaurants(
        request,
      ).timeout(const Duration(seconds: 15));
      final matching = restaurants.where((r) => r.id == restaurantId);
      if (matching.isEmpty) {
        throw const _BoxListFailure(
          'Restoran tidak ditemukan atau sudah tidak tersedia.',
        );
      }
      final restaurant = matching.first;
      final boxes = useInitial && widget.initialBoxes != null
          ? widget.initialBoxes!
          : await FoodService.fetchBoxes(request, restaurantId: restaurantId);
      _restaurantName = restaurant.nama;
      return boxes
          .where((box) => box.restaurantId == restaurantId)
          .map((box) => box.withRestaurantAddress(restaurant.alamat))
          .toList();
    } on _BoxListFailure {
      rethrow;
    } catch (_) {
      throw const _BoxListFailure('Gagal memuat paket. Silakan coba lagi.');
    }
  }

  Future<void> _checkout(Box box) async {
    if (_openingCheckout) return;
    _openingCheckout = true;
    await Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (_) => CheckoutPage(box: box)),
    );
    if (mounted) _openingCheckout = false;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pilih Surprise Box')),
      body: SafeArea(
        child: FutureBuilder<List<Box>>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Text(
                    (snapshot.error as _BoxListFailure).message,
                    key: const ValueKey('box-list-error'),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: () => setState(() {
                      _future = _fetchBoxes();
                    }),
                    child: const Text('Coba lagi'),
                  ),
                ],
              );
            }
            final boxes = snapshot.data!;
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (_restaurantName != null) ...[
                  Text(
                    _restaurantName!,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),
                ],
                if (boxes.isEmpty) const Text('Belum ada paket tersedia.'),
                if (widget.restaurantId != null && boxes.isNotEmpty)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 12),
                    child: Text(
                      'Stok dan waktu pickup mengikuti data terakhir. '
                      'Ketersediaan diperiksa kembali saat memesan.',
                    ),
                  ),
                for (final box in boxes)
                  Card(
                    key: ValueKey('food-box-${box.id}'),
                    color: Colors.white,
                    child: ListTile(
                      contentPadding: const EdgeInsets.all(16),
                      title: Text(box.namaPaket),
                      subtitle: Text(
                        '${box.restoran}\n'
                        '${rupiah(box.hargaDiskon)} - stok ${box.stok}'
                        '${widget.restaurantId == null ? '' : _pickupLabel(box)}',
                      ),
                      onTap:
                          widget.restaurantId == null ||
                              box.isAvailableAt(DateTime.now()) != false
                          ? () => _checkout(box)
                          : null,
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  String _pickupLabel(Box box) => switch (box.isAvailableAt(DateTime.now())) {
    true => '\nDalam waktu pickup',
    false => box.stok <= 0 ? '\nStok habis' : '\nDi luar waktu pickup',
    null => '\nWaktu pickup belum diketahui',
  };
}

class _BoxListFailure implements Exception {
  const _BoxListFailure(this.message);
  final String message;
}
