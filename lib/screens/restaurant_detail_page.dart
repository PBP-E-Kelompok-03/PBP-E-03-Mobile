import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../config.dart';
import '../models/box.dart';
import '../models/order.dart';
import '../models/restaurant.dart';
import '../providers/order_provider.dart';
import '../services/food_service.dart';
import '../widgets/food_image.dart';
import 'order_detail.dart';

typedef RestaurantDetailFetcher =
    Future<Restaurant> Function(CookieRequest request, int restaurantId);

typedef OrderSubmitter =
    Future<Map<String, dynamic>> Function(
      CookieRequest request,
      int boxId,
      int jumlah,
    );

class RestaurantDetailPage extends StatefulWidget {
  final int restaurantId;
  final Restaurant? initialRestaurant;
  final VoidCallback? onOpenMap;
  final RestaurantDetailFetcher? detailFetcher;
  final OrderSubmitter? orderSubmitter;

  const RestaurantDetailPage({
    super.key,
    required this.restaurantId,
    this.initialRestaurant,
    this.onOpenMap,
    this.detailFetcher,
    this.orderSubmitter,
  });

  @override
  State<RestaurantDetailPage> createState() => _RestaurantDetailPageState();
}

class _RestaurantDetailPageState extends State<RestaurantDetailPage> {
  static const int _maxPerOrder = 3;

  Restaurant? _restaurant;
  bool _isLoading = true;
  String? _error;

  Box? _selectedBox;
  int _selectedQty = 0;
  bool _bringOwnContainer = true;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _restaurant = widget.initialRestaurant;
    _initDefaultSelection(widget.initialRestaurant);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadDetail();
    });
  }

  void _initDefaultSelection(Restaurant? restaurant) {
    if (restaurant == null || _selectedBox != null) return;
    for (final box in restaurant.surpriseBoxes) {
      if (box.stok > 0) {
        _selectedBox = box;
        _selectedQty = 1;
        break;
      }
    }
  }

  Future<void> _loadDetail() async {
    final request = context.read<CookieRequest>();
    final fetcher = widget.detailFetcher ?? FoodService.fetchRestaurantDetail;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final detail = await fetcher(request, widget.restaurantId);
      if (!mounted) return;
      setState(() {
        _restaurant = detail;
        _isLoading = false;
        if (_selectedBox != null) {
          final updated = detail.surpriseBoxes
              .where((b) => b.id == _selectedBox!.id && b.stok > 0)
              .toList();
          if (updated.isNotEmpty) {
            _selectedBox = updated.first;
            final cap = _maxQtyFor(_selectedBox!);
            if (_selectedQty > cap) _selectedQty = cap;
          } else {
            _selectedBox = null;
            _selectedQty = 0;
          }
        }
        _initDefaultSelection(detail);
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  int _maxQtyFor(Box box) => box.stok < _maxPerOrder ? box.stok : _maxPerOrder;

  void _selectBox(Box box) {
    if (box.stok <= 0) return;
    setState(() {
      _selectedBox = box;
      _selectedQty = 1;
    });
  }

  void _incrementQty() {
    final box = _selectedBox;
    if (box == null) return;
    final maxQty = _maxQtyFor(box);
    if (_selectedQty < maxQty) {
      setState(() => _selectedQty++);
    }
  }

  void _decrementQty() {
    if (_selectedQty <= 1) {
      setState(() {
        _selectedBox = null;
        _selectedQty = 0;
      });
    } else {
      setState(() => _selectedQty--);
    }
  }

  double get _subtotal {
    if (_selectedBox == null || _selectedQty <= 0) return 0;
    return _selectedBox!.hargaDiskon * _selectedQty;
  }

  double get _totalHemat {
    if (_selectedBox == null || _selectedQty <= 0) return 0.0;
    final diff = _selectedBox!.hargaNormal - _selectedBox!.hargaDiskon;
    return (diff > 0 ? diff : 0.0) * _selectedQty;
  }

  Future<void> _submitReservation() async {
    final box = _selectedBox;
    if (box == null || _selectedQty <= 0 || _isSubmitting) return;

    final request = context.read<CookieRequest>();
    setState(() => _isSubmitting = true);

    try {
      Map<String, dynamic> response;
      if (widget.orderSubmitter != null) {
        response = await widget.orderSubmitter!(request, box.id, _selectedQty);
      } else {
        final raw = await request.postJson(
          '$baseUrl/api/order/orders/',
          jsonEncode({'box_id': box.id, 'jumlah': _selectedQty}),
        );
        if (!mounted) return;
        if (raw is! Map) {
          showSnack(context, errorMessage(raw));
          return;
        }
        response = Map<String, dynamic>.from(raw);
      }

      if (!mounted) return;
      if (response['id'] == null) {
        showSnack(context, errorMessage(response));
        return;
      }

      final order = Order.fromJson(response);
      final orderProvider = Provider.of<OrderProvider?>(context, listen: false);
      orderProvider?.upsert(order);

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => OrderDetailPage(order: order)),
      );
    } catch (_) {
      if (mounted) {
        showSnack(context, 'Tidak dapat terhubung ke server. Coba lagi.');
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  String _initialsFor(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return 'DS';
    final parts = trimmed
        .split(RegExp(r'[\s._-]+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return trimmed.length >= 2
        ? trimmed.substring(0, 2).toUpperCase()
        : trimmed.toUpperCase();
  }

  String _formatDate(DateTime? dt) {
    if (dt == null) return '';
    final d = dt.day.toString().padLeft(2, '0');
    final m = dt.month.toString().padLeft(2, '0');
    return '$d/$m/${dt.year}';
  }

  @override
  Widget build(BuildContext context) {
    final request = context.watch<CookieRequest>();
    final isPartner = request.jsonData['role'] == 'partner';
    final restaurant = _restaurant;

    if (restaurant == null && _isLoading) {
      return const Scaffold(
        backgroundColor: kSurfaceSoft,
        body: Center(child: CircularProgressIndicator(color: kPrimaryGreen)),
      );
    }

    if (restaurant == null && _error != null) {
      return Scaffold(
        backgroundColor: kSurfaceSoft,
        appBar: AppBar(
          backgroundColor: kPrimaryGreen,
          foregroundColor: Colors.white,
          title: const Text('Detail Restoran'),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.wifi_off, size: 48, color: kMutedText),
                const SizedBox(height: 12),
                Text(
                  _error!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: kInkDark, fontSize: 14),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: kPrimaryGreen),
                  onPressed: _loadDetail,
                  child: const Text('Coba lagi'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final current = restaurant!;
    return Scaffold(
      backgroundColor: kSurfaceSoft,
      body: RefreshIndicator(
        color: kPrimaryGreen,
        onRefresh: _loadDetail,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(child: _buildHeroAndInfo(current)),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  if (_isLoading)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 12),
                      child: LinearProgressIndicator(
                        color: kPrimaryGreen,
                        backgroundColor: kMintSoft,
                      ),
                    ),
                  if (_error != null) _buildInlineError(),
                  _buildPackagesSection(current),
                  if (_selectedBox != null && _selectedQty > 0) ...[
                    const SizedBox(height: 16),
                    _buildOrderNoteCard(),
                    const SizedBox(height: 16),
                    _buildSummaryCard(),
                  ],
                  const SizedBox(height: 20),
                  _buildReviewsSection(current),
                ]),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _buildStickyCheckoutBar(isPartner),
    );
  }

  Widget _buildHeroAndInfo(Restaurant restaurant) {
    final isOpen = restaurant.totalStok > 0;
    final ratingText = restaurant.reviewCount > 0
        ? '${restaurant.ratingAvg.toStringAsFixed(1)}  ${restaurant.reviewCount} ulasan'
        : 'Belum ada ulasan';

    return Stack(
      children: [
        FoodImage(
          imageUrl: restaurant.imageUrl,
          width: double.infinity,
          height: 220,
          borderRadius: BorderRadius.zero,
        ),
        SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Material(
                  color: Colors.white,
                  shape: const CircleBorder(),
                  elevation: 2,
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () => Navigator.maybePop(context),
                    child: const Padding(
                      padding: EdgeInsets.all(8),
                      child: Icon(
                        Icons.chevron_left,
                        color: kInkDark,
                        size: 22,
                      ),
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.08),
                        blurRadius: 6,
                      ),
                    ],
                  ),
                  child: Text(
                    isOpen ? 'Tersedia' : 'Stok Habis',
                    style: TextStyle(
                      color: isOpen ? kPrimaryGreen : kMutedText,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 196, 16, 0),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: kBorderSoft),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        restaurant.nama,
                        style: const TextStyle(
                          color: kInkDark,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: kMintSoft,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text(
                        'Terverifikasi',
                        style: TextStyle(
                          color: kPrimaryGreen,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(Icons.star, color: kBadgeOrange, size: 15),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        ratingText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: kInkDark,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: kHeaderDarkGreen,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '${restaurant.totalStok} paket tersisa',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        restaurant.alamat,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: kMutedText, fontSize: 12),
                      ),
                    ),
                    if (widget.onOpenMap != null) ...[
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: widget.onOpenMap,
                        child: const Text(
                          'Buka peta',
                          style: TextStyle(
                            color: kPrimaryGreen,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: kPickupRed,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              restaurant.jamAmbilLabel,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12.5,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 2),
                            const Text(
                              'Tunjukkan kode pickup saat mengambil pesanan',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 10.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Text(
                          'Hari ini',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 10.5,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildInlineError() {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF2F2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFFECACA)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: kPickupRed, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _error!,
              style: const TextStyle(color: kPickupRed, fontSize: 12),
            ),
          ),
          TextButton(onPressed: _loadDetail, child: const Text('Muat ulang')),
        ],
      ),
    );
  }

  Widget _buildPackagesSection(Restaurant restaurant) {
    final boxes = restaurant.surpriseBoxes;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Pilih paket',
              style: TextStyle(
                color: kInkDark,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: kMintSoft,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '${boxes.length} varian',
                style: const TextStyle(
                  color: kPrimaryGreen,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (_isLoading && boxes.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: kBorderSoft),
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: kPrimaryGreen,
                  ),
                ),
                SizedBox(width: 10),
                Text(
                  'Memuat daftar paket...',
                  style: TextStyle(color: kMutedText, fontSize: 13),
                ),
              ],
            ),
          )
        else if (boxes.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: kBorderSoft),
            ),
            child: const Text(
              'Belum ada paket Surprise Box aktif di restoran ini.',
              textAlign: TextAlign.center,
              style: TextStyle(color: kMutedText, fontSize: 13),
            ),
          )
        else
          for (var i = 0; i < boxes.length; i++) ...[
            _buildBoxCard(boxes[i]),
            if (i < boxes.length - 1) const SizedBox(height: 12),
          ],
      ],
    );
  }

  Widget _buildBoxCard(Box box) {
    final isSelected = _selectedBox?.id == box.id && _selectedQty > 0;
    final maxQty = _maxQtyFor(box);
    final outOfStock = box.stok <= 0;

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isSelected ? kPrimaryGreen : kBorderSoft,
          width: isSelected ? 1.8 : 1,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 92,
            height: 100,
            child: Stack(
              children: [
                FoodImage(
                  imageUrl: box.imageUrl,
                  width: 92,
                  height: 100,
                  borderRadius: BorderRadius.circular(12),
                ),
                if (box.diskonPersen > 0)
                  Positioned(
                    top: 6,
                    left: 6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: kPrimaryGreen,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        'Hemat ${box.diskonPersen}%',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        box.namaPaket,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: kInkDark,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: outOfStock
                            ? const Color(0xFFF3F4F6)
                            : kBadgeYellowSoft,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        outOfStock ? 'Habis' : 'Sisa ${box.stok} box',
                        style: TextStyle(
                          color: outOfStock ? kMutedText : kBadgeYellowText,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                const Text(
                  'Maks. $_maxPerOrder box per pesanan',
                  style: TextStyle(color: kMutedText, fontSize: 11),
                ),
                const SizedBox(height: 10),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (box.hargaNormal > box.hargaDiskon)
                            Text(
                              rupiahFormatted(box.hargaNormal),
                              style: const TextStyle(
                                color: Color(0xFFA3A3A3),
                                fontSize: 11,
                                decoration: TextDecoration.lineThrough,
                              ),
                            ),
                          Text(
                            rupiahFormatted(box.hargaDiskon),
                            style: const TextStyle(
                              color: kPrimaryGreen,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (isSelected)
                      Container(
                        height: 32,
                        decoration: BoxDecoration(
                          color: kMintSoft,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: kPrimaryGreen),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              style: IconButton.styleFrom(
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                padding: EdgeInsets.zero,
                                minimumSize: const Size(30, 30),
                              ),
                              constraints: const BoxConstraints.tightFor(
                                width: 30,
                                height: 30,
                              ),
                              icon: const Icon(
                                Icons.remove,
                                size: 16,
                                color: kPrimaryGreen,
                              ),
                              tooltip: 'Kurangi',
                              onPressed: _decrementQty,
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                              ),
                              child: Text(
                                '$_selectedQty',
                                style: const TextStyle(
                                  color: kInkDark,
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            IconButton(
                              style: IconButton.styleFrom(
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                padding: EdgeInsets.zero,
                                minimumSize: const Size(30, 30),
                              ),
                              constraints: const BoxConstraints.tightFor(
                                width: 30,
                                height: 30,
                              ),
                              icon: Icon(
                                Icons.add,
                                size: 16,
                                color: _selectedQty < maxQty
                                    ? kPrimaryGreen
                                    : Colors.grey,
                              ),
                              tooltip: 'Tambah',
                              onPressed: _selectedQty < maxQty
                                  ? _incrementQty
                                  : null,
                            ),
                          ],
                        ),
                      )
                    else
                      FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: kPrimaryGreen,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 6,
                          ),
                          minimumSize: const Size(0, 32),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        onPressed: outOfStock ? null : () => _selectBox(box),
                        child: Text(
                          outOfStock ? 'Habis' : '+ Tambah',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOrderNoteCard() {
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
          const Text(
            'Catatan pesanan',
            style: TextStyle(
              color: kInkDark,
              fontSize: 14.5,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          InkWell(
            onTap: () =>
                setState(() => _bringOwnContainer = !_bringOwnContainer),
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: kMintSoft,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(
                    _bringOwnContainer
                        ? Icons.check_circle
                        : Icons.radio_button_unchecked,
                    color: kPrimaryGreen,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Bawa wadah sendiri',
                          style: TextStyle(
                            color: kInkDark,
                            fontSize: 12.5,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          'Bantu kurangi limbah kemasan sekali pakai',
                          style: TextStyle(color: kPrimaryGreen, fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard() {
    final box = _selectedBox!;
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
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Ringkasan pembayaran',
                style: TextStyle(
                  color: kInkDark,
                  fontSize: 14.5,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: kMintSoft,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'Bayar tunai di kasir',
                  style: TextStyle(
                    color: kPrimaryGreen,
                    fontSize: 10.5,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Subtotal (${_selectedQty}x ${box.namaPaket})',
                  style: const TextStyle(color: kMutedText, fontSize: 12.5),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                rupiahFormatted(_subtotal),
                style: const TextStyle(
                  color: kInkDark,
                  fontSize: 12.5,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Total hemat',
                style: TextStyle(
                  color: kPrimaryGreen,
                  fontSize: 12.5,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                rupiahFormatted(_totalHemat),
                style: const TextStyle(
                  color: kPrimaryGreen,
                  fontSize: 12.5,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildReviewsSection(Restaurant restaurant) {
    final reviews = restaurant.reviews;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Ulasan pelanggan',
              style: TextStyle(
                color: kInkDark,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            if (restaurant.reviewCount > 0)
              Text(
                '${restaurant.ratingAvg.toStringAsFixed(1)} / 5 (${restaurant.reviewCount})',
                style: const TextStyle(
                  color: kPrimaryGreen,
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        if (_isLoading && reviews.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: kBorderSoft),
            ),
            child: const Text(
              'Memuat ulasan...',
              style: TextStyle(color: kMutedText, fontSize: 12.5),
            ),
          )
        else if (reviews.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: kBorderSoft),
            ),
            child: const Text(
              'Belum ada ulasan untuk restoran ini.',
              style: TextStyle(color: kMutedText, fontSize: 12.5),
            ),
          )
        else
          for (var i = 0; i < reviews.length; i++) ...[
            _buildReviewCard(reviews[i]),
            if (i < reviews.length - 1) const SizedBox(height: 10),
          ],
      ],
    );
  }

  Widget _buildReviewCard(RestaurantReview review) {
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
            children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: kMintSoft,
                child: Text(
                  _initialsFor(review.reviewer),
                  style: const TextStyle(
                    color: kPrimaryGreen,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      review.reviewer,
                      style: const TextStyle(
                        color: kInkDark,
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (review.createdAt != null)
                      Text(
                        _formatDate(review.createdAt),
                        style: const TextStyle(color: kMutedText, fontSize: 11),
                      ),
                  ],
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: List.generate(
                  5,
                  (idx) => Icon(
                    idx < review.rating ? Icons.star : Icons.star_border,
                    color: kBadgeOrange,
                    size: 14,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            review.comment,
            style: const TextStyle(
              color: kMutedText,
              fontSize: 12.5,
              height: 1.35,
            ),
          ),

          // Menampilkan tags ulasan
          if (review.tags.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: review.tags.map((tag) {
                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: kMintSoft,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    tag,
                    style: const TextStyle(
                      color: kPrimaryGreen,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
          if (review.ownerReply.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: kSurfaceSoft,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                'Balasan mitra: ${review.ownerReply}',
                style: const TextStyle(color: kInkDark, fontSize: 11.5),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStickyCheckoutBar(bool isPartner) {
    final hasSelection = _selectedBox != null && _selectedQty > 0;
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: const Border(top: BorderSide(color: kBorderSoft)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 10,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              child: hasSelection
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Total tunai (Hemat ${rupiahFormatted(_totalHemat)})',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: kMutedText,
                            fontSize: 10.5,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          rupiahFormatted(_subtotal),
                          style: const TextStyle(
                            color: kPrimaryGreen,
                            fontSize: 19,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    )
                  : const Text(
                      'Pilih paket untuk reservasi',
                      style: TextStyle(color: kMutedText, fontSize: 12.5),
                    ),
            ),
            const SizedBox(width: 12),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: kPrimaryGreen,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 13,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: (!hasSelection || isPartner || _isSubmitting)
                  ? null
                  : _submitReservation,
              child: _isSubmitting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(
                      isPartner ? 'Mode Mitra' : 'Konfirmasi reservasi',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
