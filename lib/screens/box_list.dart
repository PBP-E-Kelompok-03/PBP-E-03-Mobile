import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../config.dart';
import '../services/order_service.dart';
import '../core/app_routes.dart';
import '../models/box.dart';
import '../services/food_service.dart';

/// Existing checkout entry, optionally scoped to a verified Food restaurant ID.
class BoxListPage extends StatefulWidget {
  const BoxListPage({
    super.key,
    this.restaurantId,
    this.initialBoxes,
  });

  final int? restaurantId;

  /// Reuse the map's catalogue on entry; retry fetches fresh data.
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
        final response = await OrderService.fetchBoxes(request);

        return (response as List)
            .map((json) => Box.fromJson(json))
            .toList();
      }

      final restaurants = await FoodService.fetchRestaurants(
        request,
      ).timeout(const Duration(seconds: 15));

      final matching = restaurants.where(
        (restaurant) => restaurant.id == restaurantId,
      );

      if (matching.isEmpty) {
        throw const _BoxListFailure(
          'Restoran tidak ditemukan atau sudah tidak tersedia.',
        );
      }

      final restaurant = matching.first;

      final boxes = useInitial && widget.initialBoxes != null
          ? widget.initialBoxes!
          : await FoodService.fetchBoxes(
              request,
              restaurantId: restaurantId,
            );

      _restaurantName = restaurant.nama;

      return boxes
          .where((box) => box.restaurantId == restaurantId)
          .map(
            (box) => box.withRestaurantAddress(
              restaurant.alamat,
            ),
          )
          .toList();
    } on _BoxListFailure {
      rethrow;
    } catch (_) {
      throw const _BoxListFailure(
        'Gagal memuat paket. Silakan coba lagi.',
      );
    }
  }

  Future<void> _checkout(Box box) async {
    if (_openingCheckout) return;

    _openingCheckout = true;

    try {
      await Navigator.pushNamed(
        context,
        AppRoutes.checkout,
        arguments: box,
      );
    } finally {
      _openingCheckout = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pilih Surprise Box'),
      ),
      body: SafeArea(
        child: FutureBuilder<List<Box>>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(
                child: CircularProgressIndicator(),
              );
            }

            if (snapshot.hasError) {
              final error = snapshot.error;
              final message = error is _BoxListFailure
                  ? error.message
                  : 'Gagal memuat paket. Silakan coba lagi.';

              return ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  const Icon(Icons.wifi_off, size: 56, color: Colors.grey),
                  const SizedBox(height: 12),
                  Text(
                    message,
                    key: const ValueKey('box-list-error'),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: () {
                      setState(() {
                        _future = _fetchBoxes();
                      });
                    },
                    child: const Text('Coba lagi'),
                  ),
                ],
              );
            }

            final boxes = snapshot.data ?? <Box>[];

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

                if (boxes.isEmpty)
                  const Text('Belum ada paket tersedia.'),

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
                      onTap: widget.restaurantId == null ||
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

  String _pickupLabel(Box box) {
    return switch (box.isAvailableAt(DateTime.now())) {
      true => '\nDalam waktu pickup',
      false => box.stok <= 0
          ? '\nStok habis'
          : '\nDi luar waktu pickup',
      null => '\nWaktu pickup belum diketahui',
    };
  }
}

class _BoxListFailure implements Exception {
  const _BoxListFailure(this.message);

  final String message;
}
