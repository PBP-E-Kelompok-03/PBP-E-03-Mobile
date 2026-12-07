import 'dart:async';

import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../config.dart';
import '../models/restaurant.dart';
import '../services/food_service.dart';
import '../widgets/food_image.dart';
import 'my_restaurants_page.dart';
import 'restaurant_detail_page.dart';

typedef RestaurantFetcher = Future<List<Restaurant>> Function(
  CookieRequest request, {
  String? query,
  String? sort,
});

class FoodHomePage extends StatefulWidget {
  final VoidCallback? onOpenMap;
  final VoidCallback? onOpenOrders;
  final void Function(Restaurant restaurant)? onSelectRestaurant;
  final VoidCallback? onLogout;
  final RestaurantFetcher? fetcher;

  const FoodHomePage({
    super.key,
    this.onOpenMap,
    this.onOpenOrders,
    this.onSelectRestaurant,
    this.onLogout,
    this.fetcher,
  });

  @override
  State<FoodHomePage> createState() => _FoodHomePageState();
}

class _FoodHomePageState extends State<FoodHomePage> {
  static const List<String> _filters = [
    'Semua',
    'Stok Tersedia',
    'Hemat ≥ 50%',
    'Rating ≥ 4.5',
  ];

  static const Map<String, String> _sortLabels = {
    'default': 'Default',
    'harga': 'Termurah',
    'stok': 'Stok Banyak',
    'rating': 'Rating',
    'diskon': 'Diskon',
  };

  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;

  String _selectedFilter = 'Semua';
  String? _selectedSort;
  bool _isLoading = true;
  String? _error;
  List<Restaurant> _restaurants = const [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadRestaurants();
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadRestaurants() async {
    final request = context.read<CookieRequest>();
    final fetcher = widget.fetcher ?? FoodService.fetchRestaurants;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final results = await fetcher(
        request,
        query: _searchController.text,
        sort: _selectedSort,
      );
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

  void _onSearchChanged(String value) {
    setState(() {});
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (mounted) _loadRestaurants();
    });
  }

  List<Restaurant> get _filteredRestaurants {
    return _restaurants.where((r) {
      switch (_selectedFilter) {
        case 'Stok Tersedia':
          return r.totalStok > 0;
        case 'Hemat ≥ 50%':
          return r.diskonPersenMax >= 50;
        case 'Rating ≥ 4.5':
          return r.ratingAvg >= 4.5;
        default:
          return true;
      }
    }).toList();
  }

  String _userInitials(CookieRequest request) {
    final raw = request.jsonData['username']?.toString().trim() ?? '';
    if (raw.isEmpty) return 'DS';
    final parts = raw.split(RegExp(r'[\s._-]+')).where((p) => p.isNotEmpty).toList();
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return raw.length >= 2
        ? raw.substring(0, 2).toUpperCase()
        : raw.toUpperCase();
  }

  Future<void> _handleSelect(Restaurant restaurant) async {
    if (widget.onSelectRestaurant != null) {
      widget.onSelectRestaurant!(restaurant);
      return;
    }
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RestaurantDetailPage(
          restaurantId: restaurant.id,
          initialRestaurant: restaurant,
          onOpenMap: widget.onOpenMap == null
              ? null
              : () {
                  Navigator.pop(context);
                  widget.onOpenMap!();
                },
        ),
      ),
    );
    if (mounted) {
      _loadRestaurants();
    }
  }

  Future<void> _openMyRestaurants() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const MyRestaurantsPage()),
    );
    if (mounted) {
      _loadRestaurants();
    }
  }

  void _resetFilters() {
    _searchController.clear();
    setState(() {
      _selectedFilter = 'Semua';
      _selectedSort = null;
    });
    _loadRestaurants();
  }

  @override
  Widget build(BuildContext context) {
    final request = context.watch<CookieRequest>();
    final isPartner = request.jsonData['role'] == 'partner';
    final filtered = _filteredRestaurants;
    final totalStok = _restaurants.fold<int>(0, (sum, r) => sum + r.totalStok);
    final filteredStok = filtered.fold<int>(0, (sum, r) => sum + r.totalStok);

    return ColoredBox(
      color: kSurfaceSoft,
      child: Column(
        children: [
          _buildHeader(request, isPartner: isPartner),
          Expanded(
            child: RefreshIndicator(
              color: kPrimaryGreen,
              onRefresh: _loadRestaurants,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                children: [
                  if (isPartner) ...[
                    _buildPartnerBanner(),
                    const SizedBox(height: 14),
                  ],
                  _buildFilterChips(),
                  const SizedBox(height: 16),
                  _buildPromoBanner(totalStok, _restaurants.length),
                  const SizedBox(height: 18),
                  _buildSectionHeader(filtered.length, filteredStok),
                  const SizedBox(height: 12),
                  _buildContent(filtered),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(CookieRequest request, {required bool isPartner}) {
    final initials = _userInitials(request);
    return Container(
      color: kHeaderDarkGreen,
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: widget.onOpenMap,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'LOKASI KAMU',
                              style: TextStyle(
                                color: kAccentMint,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.6,
                              ),
                            ),
                            const SizedBox(height: 3),
                            const Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    'Jakarta & Depok',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 15,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                SizedBox(width: 4),
                                Icon(
                                  Icons.keyboard_arrow_down,
                                  color: Colors.white,
                                  size: 18,
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: kHeaderDarkGreen,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: kAccentMint.withValues(alpha: 0.35),
                                ),
                              ),
                              child: const Text(
                                'Radius 3 km',
                                style: TextStyle(
                                  color: Color(0xFFCBD5E1),
                                  fontSize: 10,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                PopupMenuButton<String>(
                  tooltip: 'Menu akun',
                  onSelected: (value) {
                    if (value == 'my_restaurants') {
                      _openMyRestaurants();
                    } else if (value == 'orders' &&
                        widget.onOpenOrders != null) {
                      widget.onOpenOrders!();
                    } else if (value == 'logout' && widget.onLogout != null) {
                      widget.onLogout!();
                    }
                  },
                  itemBuilder: (context) => [
                    if (isPartner)
                      const PopupMenuItem<String>(
                        value: 'my_restaurants',
                        child: Row(
                          children: [
                            Icon(Icons.storefront_outlined,
                                size: 18, color: kPrimaryGreen),
                            SizedBox(width: 8),
                            Text('Kelola Restoran'),
                          ],
                        ),
                      ),
                    if (widget.onOpenOrders != null)
                      const PopupMenuItem<String>(
                        value: 'orders',
                        child: Row(
                          children: [
                            Icon(Icons.shopping_bag_outlined,
                                size: 18, color: kInkDark),
                            SizedBox(width: 8),
                            Text('Pesanan Saya'),
                          ],
                        ),
                      ),
                    const PopupMenuItem<String>(
                      value: 'logout',
                      child: Row(
                        children: [
                          Icon(Icons.logout, size: 18, color: kInkDark),
                          SizedBox(width: 8),
                          Text('Keluar'),
                        ],
                      ),
                    ),
                  ],
                  child: Container(
                    width: 38,
                    height: 38,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      initials,
                      style: const TextStyle(
                        color: kHeaderDarkGreen,
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Container(
              height: 46,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.12),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: TextField(
                controller: _searchController,
                onChanged: _onSearchChanged,
                onSubmitted: (_) {
                  _debounce?.cancel();
                  _loadRestaurants();
                },
                textInputAction: TextInputAction.search,
                style: const TextStyle(fontSize: 13, color: kInkDark),
                decoration: InputDecoration(
                  hintText: 'Cari restoran, roti, atau menu...',
                  hintStyle:
                      const TextStyle(fontSize: 13, color: Color(0xFF6B7280)),
                  prefixIcon:
                      const Icon(Icons.search, color: kMutedText, size: 20),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.close,
                              color: kMutedText, size: 18),
                          onPressed: () {
                            _searchController.clear();
                            _debounce?.cancel();
                            setState(() {});
                            _loadRestaurants();
                          },
                        )
                      : null,
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 13),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPartnerBanner() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: kPrimaryGreen.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: const BoxDecoration(
              color: kMintSoft,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.storefront, color: kPrimaryGreen, size: 20),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Mode Mitra Restoran',
                  style: TextStyle(
                    color: kInkDark,
                    fontSize: 13.5,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'Kelola gerai dan paket Surprise Box kamu',
                  style: TextStyle(color: kMutedText, fontSize: 11.5),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: kPrimaryGreen,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              minimumSize: const Size(0, 34),
            ),
            onPressed: _openMyRestaurants,
            child: const Text(
              'Kelola Restoran',
              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChips() {
    return SizedBox(
      height: 36,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _filters.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final label = _filters[index];
          final isSelected = _selectedFilter == label;
          return GestureDetector(
            onTap: () => setState(() => _selectedFilter = label),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: isSelected ? kPrimaryGreen : Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isSelected ? kPrimaryGreen : kBorderSoft,
                ),
              ),
              child: Text(
                label,
                style: TextStyle(
                  color: isSelected ? Colors.white : kInkDark,
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildPromoBanner(int totalStok, int openStoreCount) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: kHeaderDarkGreen,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: kHeaderDarkGreen,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: kAccentMint.withValues(alpha: 0.25),
                    ),
                  ),
                  child: Text(
                    '$totalStok box tersisa hari ini',
                    style: const TextStyle(
                      color: kAccentMint,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Surprise Box hari ini',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Makanan berkualitas dari mitra lokal,\ndiskon hingga 70%.',
                  style: TextStyle(
                    color: Color(0xFFCBD5E1),
                    fontSize: 11,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: kAccentMint,
                    foregroundColor: kHeaderDarkGreen,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 8),
                    minimumSize: const Size(0, 32),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                  onPressed: widget.onOpenMap,
                  child: const Text(
                    'Lihat gerai di peta',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 84,
            height: 118,
            decoration: BoxDecoration(
              color: kHeaderDarkGreen,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: kAccentMint.withValues(alpha: 0.25),
              ),
            ),
            alignment: Alignment.center,
            child: Text(
              '$openStoreCount gerai\nbuka',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: kAccentMint,
                fontSize: 12,
                fontWeight: FontWeight.bold,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(int restoCount, int boxCount) {
    final activeSortKey = _selectedSort ?? 'default';
    final sortLabel =
        _selectedSort == null ? 'Urutkan' : (_sortLabels[activeSortKey] ?? 'Urutkan');

    return Row(
      children: [
        Expanded(
          child: Row(
            children: [
              Flexible(
                child: Text(
                  '$restoCount restoran siap diambil',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: kInkDark,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: kPrimaryGreen,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '$boxCount box',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        PopupMenuButton<String>(
          onSelected: (value) {
            setState(() {
              _selectedSort = value == 'default' ? null : value;
            });
            _loadRestaurants();
          },
          itemBuilder: (context) => _sortLabels.entries
              .map(
                (entry) => PopupMenuItem<String>(
                  value: entry.key,
                  child: Row(
                    children: [
                      if ((_selectedSort ?? 'default') == entry.key)
                        const Icon(Icons.check, size: 16, color: kPrimaryGreen)
                      else
                        const SizedBox(width: 16),
                      const SizedBox(width: 8),
                      Text(entry.value),
                    ],
                  ),
                ),
              )
              .toList(),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                sortLabel,
                style: const TextStyle(
                  color: kPrimaryGreen,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(width: 2),
              const Icon(
                Icons.keyboard_arrow_down,
                color: kPrimaryGreen,
                size: 16,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildContent(List<Restaurant> filtered) {
    if (_isLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 48),
        child: Center(
          child: CircularProgressIndicator(color: kPrimaryGreen),
        ),
      );
    }

    if (_error != null) {
      return Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: kBorderSoft),
        ),
        child: Column(
          children: [
            const Icon(Icons.wifi_off, size: 40, color: kMutedText),
            const SizedBox(height: 12),
            Text(
              _error!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: kInkDark, fontSize: 13),
            ),
            const SizedBox(height: 12),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: kPrimaryGreen),
              onPressed: _loadRestaurants,
              child: const Text('Coba lagi'),
            ),
          ],
        ),
      );
    }

    if (filtered.isEmpty) {
      final hasActiveFilter =
          _searchController.text.trim().isNotEmpty ||
              _selectedFilter != 'Semua' ||
              _selectedSort != null;
      return Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: kBorderSoft),
        ),
        child: Column(
          children: [
            const Icon(Icons.storefront_outlined, size: 40, color: kMutedText),
            const SizedBox(height: 10),
            const Text(
              'Belum ada restoran yang sesuai.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: kInkDark,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (hasActiveFilter) ...[
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: _resetFilters,
                child: const Text('Reset filter'),
              ),
            ],
          ],
        ),
      );
    }

    return Column(
      children: [
        for (var i = 0; i < filtered.length; i++) ...[
          _RestaurantCard(
            restaurant: filtered[i],
            onTap: () => _handleSelect(filtered[i]),
          ),
          if (i < filtered.length - 1) const SizedBox(height: 12),
        ],
      ],
    );
  }
}

class _RestaurantCard extends StatelessWidget {
  final Restaurant restaurant;
  final VoidCallback onTap;

  const _RestaurantCard({
    required this.restaurant,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final stockLow = restaurant.totalStok <= 3;
    final hasPrice = restaurant.hargaDiskonMin != null;
    final ratingText = restaurant.reviewCount > 0
        ? '${restaurant.ratingAvg.toStringAsFixed(1)} (${restaurant.reviewCount} ulasan)'
        : 'Belum ada ulasan';

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: kBorderSoft),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 108,
              height: 120,
              child: Stack(
                children: [
                  FoodImage(
                    imageUrl: restaurant.imageUrl,
                    width: 108,
                    height: 120,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  Positioned(
                    top: 6,
                    left: 6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: stockLow ? kBadgeOrange : kPrimaryGreen,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        'Sisa ${restaurant.totalStok} box',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  if (restaurant.jumlahPaket > 0)
                    Positioned(
                      bottom: 6,
                      left: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '${restaurant.jumlahPaket} paket',
                          style: const TextStyle(
                            color: kInkDark,
                            fontSize: 9.5,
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
                  Text(
                    restaurant.nama,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: kInkDark,
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.star, color: kBadgeOrange, size: 14),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          ratingText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: kMutedText,
                            fontSize: 11,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Container(
                    width: double.infinity,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: kSurfaceSoft,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      restaurant.jamAmbilLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: kInkDark,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (hasPrice)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Flexible(
                          child: Text(
                            rupiahFormatted(restaurant.hargaDiskonMin!),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: kPrimaryGreen,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        if (restaurant.hargaNormalMin != null &&
                            restaurant.hargaNormalMin! >
                                restaurant.hargaDiskonMin!) ...[
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              rupiahFormatted(restaurant.hargaNormalMin!),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Color(0xFFA3A3A3),
                                fontSize: 11,
                                decoration: TextDecoration.lineThrough,
                              ),
                            ),
                          ),
                        ],
                      ],
                    )
                  else
                    const Text(
                      'Lihat paket',
                      style: TextStyle(
                        color: kPrimaryGreen,
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      if (restaurant.diskonPersenMax > 0)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: kMintSoft,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            'Hemat ${restaurant.diskonPersenMax}%',
                            style: const TextStyle(
                              color: kPrimaryGreen,
                              fontSize: 10.5,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      const Spacer(),
                      FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: kPrimaryGreen,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 18, vertical: 6),
                          minimumSize: const Size(0, 28),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                        ),
                        onPressed: onTap,
                        child: const Text(
                          'Pilih',
                          style: TextStyle(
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
      ),
    );
  }
}
