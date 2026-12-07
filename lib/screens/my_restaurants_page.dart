import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../config.dart';
import '../models/box.dart';
import '../models/restaurant.dart';
import '../services/food_service.dart';
import '../widgets/confirm_dialog.dart';
import '../widgets/food_image.dart';
import 'restaurant_form_page.dart';
import 'surprise_box_form_page.dart';

typedef MyRestaurantsFetcher = Future<List<Restaurant>> Function(
  CookieRequest request,
);

typedef PartnerDeleteAction = Future<Map<String, dynamic>> Function(
  CookieRequest request,
  int id,
);

class MyRestaurantsPage extends StatefulWidget {
  final MyRestaurantsFetcher? fetcher;
  final PartnerDeleteAction? deleteRestaurantAction;
  final PartnerDeleteAction? deleteBoxAction;
  final RestaurantSaver? onSaveRestaurant;
  final BoxSaver? onSaveBox;

  const MyRestaurantsPage({
    super.key,
    this.fetcher,
    this.deleteRestaurantAction,
    this.deleteBoxAction,
    this.onSaveRestaurant,
    this.onSaveBox,
  });

  @override
  State<MyRestaurantsPage> createState() => _MyRestaurantsPageState();
}

class _MyRestaurantsPageState extends State<MyRestaurantsPage> {
  bool _isLoading = true;
  bool _busy = false;
  String? _error;
  List<Restaurant> _restaurants = const [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadMyRestaurants();
    });
  }

  Future<void> _loadMyRestaurants() async {
    final request = context.read<CookieRequest>();
    final fetcher = widget.fetcher ?? FoodService.fetchMyRestaurants;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final results = await fetcher(request);
      if (!mounted) return;
      setState(() {
        _restaurants = results;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  Future<void> _openRestaurantForm({Restaurant? restaurant}) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => RestaurantFormPage(
          restaurant: restaurant,
          onSave: widget.onSaveRestaurant,
        ),
      ),
    );
    if (saved == true && mounted) {
      await _loadMyRestaurants();
    }
  }

  Future<void> _openBoxForm(Restaurant restaurant, {Box? box}) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => SurpriseBoxFormPage(
          restaurant: restaurant,
          box: box,
          onSave: widget.onSaveBox,
        ),
      ),
    );
    if (saved == true && mounted) {
      await _loadMyRestaurants();
    }
  }

  Future<void> _deleteRestaurant(Restaurant restaurant) async {
    if (_busy) return;
    final ok = await showConfirmDialog(
      context,
      title: 'Hapus restoran?',
      message:
          'Restoran "${restaurant.nama}" akan dinonaktifkan dari katalog.',
      confirmLabel: 'Hapus',
    );
    if (!ok || !mounted) return;

    final request = context.read<CookieRequest>();
    final action =
        widget.deleteRestaurantAction ?? FoodService.deleteRestaurant;

    setState(() => _busy = true);
    try {
      final response = await action(request, restaurant.id);
      if (!mounted) return;
      if (response['status'] == true) {
        showSnack(
          context,
          response['message']?.toString() ?? 'Restoran telah dihapus.',
          type: SnackType.success,
        );
        await _loadMyRestaurants();
      } else {
        showSnack(context, errorMessage(response));
      }
    } catch (_) {
      if (mounted) {
        showSnack(context, 'Gagal menghapus restoran. Coba lagi.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _deleteBox(Box box) async {
    if (_busy) return;
    final ok = await showConfirmDialog(
      context,
      title: 'Hapus paket?',
      message: 'Paket "${box.namaPaket}" akan dihapus dari daftar aktif.',
      confirmLabel: 'Hapus',
    );
    if (!ok || !mounted) return;

    final request = context.read<CookieRequest>();
    final action = widget.deleteBoxAction ?? FoodService.deleteSurpriseBox;

    setState(() => _busy = true);
    try {
      final response = await action(request, box.id);
      if (!mounted) return;
      if (response['status'] == true) {
        showSnack(
          context,
          response['message']?.toString() ?? 'Paket telah dihapus.',
          type: SnackType.success,
        );
        await _loadMyRestaurants();
      } else {
        showSnack(context, errorMessage(response));
      }
    } catch (_) {
      if (mounted) {
        showSnack(context, 'Gagal menghapus paket. Coba lagi.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final totalStock =
        _restaurants.fold<int>(0, (sum, r) => sum + r.totalStok);

    return Scaffold(
      backgroundColor: kSurfaceSoft,
      appBar: AppBar(
        backgroundColor: kHeaderDarkGreen,
        foregroundColor: Colors.white,
        title: const Text('Restoran Saya'),
        bottom: _busy
            ? const PreferredSize(
                preferredSize: Size.fromHeight(3),
                child: LinearProgressIndicator(
                  minHeight: 3,
                  color: kAccentMint,
                  backgroundColor: kHeaderDarkGreen,
                ),
              )
            : null,
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: kPrimaryGreen,
        foregroundColor: Colors.white,
        onPressed: _busy ? null : () => _openRestaurantForm(),
        icon: const Icon(Icons.add),
        label: const Text('Tambah Restoran'),
      ),
      body: RefreshIndicator(
        color: kPrimaryGreen,
        onRefresh: _loadMyRestaurants,
        child: _buildBody(totalStock),
      ),
    );
  }

  Widget _buildBody(int totalStock) {
    if (_isLoading) {
      return ListView(
        children: const [
          SizedBox(height: 180),
          Center(child: CircularProgressIndicator(color: kPrimaryGreen)),
        ],
      );
    }

    if (_error != null) {
      return ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 80),
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: kBorderSoft),
            ),
            child: Column(
              children: [
                const Icon(Icons.wifi_off, size: 42, color: kMutedText),
                const SizedBox(height: 12),
                Text(
                  _error!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: kInkDark, fontSize: 13),
                ),
                const SizedBox(height: 12),
                FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: kPrimaryGreen),
                  onPressed: _loadMyRestaurants,
                  child: const Text('Coba lagi'),
                ),
              ],
            ),
          ),
        ],
      );
    }

    if (_restaurants.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 80),
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: kBorderSoft),
            ),
            child: Column(
              children: [
                const Icon(Icons.storefront_outlined,
                    size: 48, color: kPrimaryGreen),
                const SizedBox(height: 12),
                const Text(
                  'Belum ada restoran milikmu.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: kInkDark,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Tambahkan restoran dan paket Surprise Box agar muncul di katalog pembeli.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: kMutedText, fontSize: 12.5),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: kPrimaryGreen),
                  onPressed: () => _openRestaurantForm(),
                  icon: const Icon(Icons.add),
                  label: const Text('Tambah Restoran'),
                ),
              ],
            ),
          ),
        ],
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: kHeaderDarkGreen,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'RINGKASAN MITRA',
                      style: TextStyle(
                        color: kAccentMint,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.6,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${_restaurants.length} restoran aktif • $totalStock box tersedia',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.storefront, color: kAccentMint, size: 28),
            ],
          ),
        ),
        const SizedBox(height: 16),
        for (var i = 0; i < _restaurants.length; i++) ...[
          _buildRestaurantCard(_restaurants[i]),
          if (i < _restaurants.length - 1) const SizedBox(height: 14),
        ],
      ],
    );
  }

  Widget _buildRestaurantCard(Restaurant restaurant) {
    final boxes = restaurant.surpriseBoxes;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: kBorderSoft),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FoodImage(
                imageUrl: restaurant.imageUrl,
                width: 72,
                height: 72,
                borderRadius: BorderRadius.circular(12),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      restaurant.nama,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: kInkDark,
                        fontSize: 15.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      restaurant.alamat,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: kMutedText, fontSize: 12),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      restaurant.jamAmbilLabel,
                      style: const TextStyle(
                        color: kPrimaryGreen,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline, color: kPickupRed),
                tooltip: 'Hapus restoran',
                onPressed: _busy ? null : () => _deleteRestaurant(restaurant),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _busy
                      ? null
                      : () => _openRestaurantForm(restaurant: restaurant),
                  icon: const Icon(Icons.edit_outlined, size: 16),
                  label: const Text('Edit Resto'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: kPrimaryGreen),
                  onPressed: _busy ? null : () => _openBoxForm(restaurant),
                  icon: const Icon(Icons.add, size: 16),
                  label: const Text('Tambah Paket'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Divider(height: 1, color: kBorderSoft),
          const SizedBox(height: 10),
          Text(
            'Daftar Surprise Box (${boxes.length})',
            style: const TextStyle(
              color: kInkDark,
              fontSize: 13,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          if (boxes.isEmpty)
            const Text(
              'Belum ada paket aktif di restoran ini.',
              style: TextStyle(color: kMutedText, fontSize: 12),
            )
          else
            for (var i = 0; i < boxes.length; i++) ...[
              _buildBoxRow(restaurant, boxes[i]),
              if (i < boxes.length - 1) const SizedBox(height: 8),
            ],
        ],
      ),
    );
  }

  Widget _buildBoxRow(Restaurant restaurant, Box box) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: kSurfaceSoft,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: kBorderSoft),
      ),
      child: Row(
        children: [
          FoodImage(
            imageUrl: box.imageUrl,
            width: 48,
            height: 48,
            borderRadius: BorderRadius.circular(10),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  box.namaPaket,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: kInkDark,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${rupiahFormatted(box.hargaDiskon)} • Stok ${box.stok}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: kMutedText, fontSize: 11.5),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.edit_outlined, size: 18, color: kPrimaryGreen),
            tooltip: 'Edit paket',
            onPressed:
                _busy ? null : () => _openBoxForm(restaurant, box: box),
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline, size: 18, color: kPickupRed),
            tooltip: 'Hapus paket',
            onPressed: _busy ? null : () => _deleteBox(box),
          ),
        ],
      ),
    );
  }
}
