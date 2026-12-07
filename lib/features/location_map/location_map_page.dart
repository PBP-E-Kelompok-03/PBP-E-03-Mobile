import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../../config.dart';
import '../../models/box.dart';
import '../../screens/box_list.dart';
import '../../services/food_service.dart';
import 'logic/location_food_search.dart';
import 'logic/location_map_filters.dart';
import 'logic/location_map_format.dart';
import 'models/restaurant_location.dart';
import 'services/device_location_service.dart';
import 'widgets/location_filter_sheet.dart';
import 'services/external_navigation_service.dart';
import 'services/location_map_service.dart';
import 'widgets/restaurant_map.dart';
import 'widgets/restaurant_map_card.dart';

/// Tab content; HomePage continues to provide the AppBar and navigation.
class LocationMapPage extends StatefulWidget {
  const LocationMapPage({
    super.key,
    this.service,
    this.navigationService,
    this.tileProvider,
    this.locationService,
    this.boxFetcher,
    this.initialRestaurantId,
    this.now,
  });

  /// Ready for callers that have a verified restaurant ID, including future orders.
  static Route<void> routeForRestaurant(int restaurantId) =>
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          appBar: AppBar(title: const Text('Peta Restoran')),
          body: LocationMapPage(initialRestaurantId: restaurantId),
        ),
      );

  final LocationMapService? service;
  final ExternalNavigationService? navigationService;
  final TileProvider? tileProvider;
  final DeviceLocationService? locationService;
  final Future<List<Box>> Function(CookieRequest request)? boxFetcher;
  final int? initialRestaurantId;
  final DateTime Function()? now;

  @override
  State<LocationMapPage> createState() => _LocationMapPageState();
}

class _LocationMapPageState extends State<LocationMapPage>
    with WidgetsBindingObserver {
  final _search = TextEditingController();
  final _cardKey = GlobalKey();
  final _mapKey = GlobalKey();
  late final _location = widget.locationService ?? DeviceLocationService();
  LocationMapFilters _filters = const LocationMapFilters();
  LatLng? _userLocation;
  DeviceLocationFailure? _locationFailure;
  bool _locating = false;
  bool _foreground = true;
  int _locationRequest = 0;
  int _locationFocus = 0;
  String? _selectionNotice;
  LocationMapService? _service;
  late final _navigation =
      widget.navigationService ?? ExternalNavigationService();
  LocationMapResult? _result;
  String? _error;
  int? _selectedId;
  bool _loading = false;
  bool _navigating = false;
  bool _openingFood = false;
  bool _foodLoading = false;
  String? _foodError;
  LocationFoodIndex? _food;
  Timer? _pickupTimer;
  DateTime get _now => widget.now?.call() ?? DateTime.now();
  bool _targetHandled = false;
  int? _focusRestaurantId;
  String? _targetNotice;

  List<RestaurantSearchMatch> get _matches => LocationFoodIndex.search(
    _result?.restaurants ?? [],
    _filters,
    food: _food,
    origin: _userLocation,
    now: _now,
  );

  List<RestaurantLocation> get _visible =>
      _matches.map((match) => match.restaurant).toList();

  @override
  void didUpdateWidget(covariant LocationMapPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialRestaurantId != widget.initialRestaurantId) {
      _targetHandled = false;
      _targetNotice = null;
      _search.clear();
      _filters = const LocationMapFilters();
      _selectedId = null;
      _focusRestaurantId = null;
      _resolveTarget();
    }
  }

  void _resolveTarget() {
    final id = widget.initialRestaurantId;
    if (_targetHandled || id == null || _result == null) return;
    _targetHandled = true;
    final found = _result!.restaurants.any((restaurant) => restaurant.id == id);
    if (found) {
      // An explicit navigation target takes priority over existing filters.
      _search.clear();
      _filters = const LocationMapFilters();
      _selectedId = id;
      _focusRestaurantId = id;
      _selectionNotice = null;
    } else {
      _targetNotice =
          'Restoran tujuan tidak ditemukan atau belum memiliki '
          'lokasi yang valid. Anda tetap dapat menjelajahi peta.';
    }
  }

  Future<void> _loadFood() async {
    if (_foodLoading) return;
    setState(() {
      _foodLoading = true;
      _foodError = null;
    });
    try {
      final request = _service!.request;
      final boxes =
          await (widget.boxFetcher?.call(request) ??
                  FoodService.fetchBoxes(request))
              .timeout(const Duration(seconds: 15));
      if (!mounted) return;
      setState(() {
        _food = LocationFoodIndex(boxes);
        _clearInvalidSelection();
      });
      _schedulePickupBoundary(boxes);
    } catch (_) {
      if (!mounted) return;
      _pickupTimer?.cancel();
      setState(() {
        _food = null;
        _foodError =
            'Paket makanan belum dapat dimuat. '
            'Pencarian sementara hanya berdasarkan nama restoran; '
            'filter harga dan ketersediaan memakai ringkasan restoran.';
        _clearInvalidSelection();
      });
    } finally {
      if (mounted) setState(() => _foodLoading = false);
    }
  }

  void _schedulePickupBoundary(List<Box> boxes) {
    _pickupTimer?.cancel();
    final now = _now;
    final upcoming = [
      for (final box in boxes)
        if (box.pickupWindowKnown) ...[
          if (box.pickupStart != null && box.pickupStart!.isAfter(now))
            box.pickupStart!,
          if (box.pickupEnd != null &&
              box.pickupEnd!.add(const Duration(milliseconds: 1)).isAfter(now))
            box.pickupEnd!.add(const Duration(milliseconds: 1)),
        ],
    ]..sort();
    if (upcoming.isEmpty) return;
    _pickupTimer = Timer(
      Duration(milliseconds: upcoming.first.difference(now).inMilliseconds + 1),
      () {
        if (!mounted) return;
        setState(_clearInvalidSelection);
        _schedulePickupBoundary(boxes);
      },
    );
  }

  Future<void> _refreshAll() async {
    await Future.wait([_loadRestaurants(), _loadFood()]);
  }

  Future<void> _openFood(RestaurantLocation restaurant) async {
    if (_openingFood) return;
    setState(() => _openingFood = true);
    final request = _service!.request;
    try {
      await Navigator.push<void>(
        context,
        MaterialPageRoute(
          builder: (_) => Provider<CookieRequest>.value(
            value: request,
            child: BoxListPage(
              restaurantId: restaurant.id,
              initialBoxes: _food?.boxesFor(restaurant.id),
            ),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _openingFood = false);
    }
  }

  Widget _foodStatus() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (_foodLoading)
        const Text('Memuat paket makanan…', key: ValueKey('food-loading')),
      if (_foodError != null) ...[
        Text(_foodError!, key: const ValueKey('food-error')),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            key: const ValueKey('retry-map-food'),
            onPressed: _foodLoading ? null : _loadFood,
            child: const Text('Coba muat makanan lagi'),
          ),
        ),
      ],
      if (_food?.hasUnknownPickup == true)
        const Text(
          'Sebagian jadwal pickup belum diketahui. Paket tersebut tidak '
          'dianggap tersedia sekarang dalam pencarian makanan.',
        ),
      if (_targetNotice != null)
        Text(_targetNotice!, key: const ValueKey('map-target-not-found')),
    ],
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _foreground = true;
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      _foreground = false;
      if (_locating && mounted) {
        _locationRequest++;
        setState(() {
          _locating = false;
          _locationFailure = const DeviceLocationFailure(
            LocationProblem.cancelled,
          );
        });
      }
    }
  }

  void _clearInvalidSelection() {
    if (_selectedId != null && _selected == null) {
      _selectedId = null;
      _selectionNotice =
          'Pilihan restoran dihapus karena tidak termasuk hasil.';
    }
  }

  Future<void> _locate() async {
    if (_locating || !_foreground) return;
    final request = ++_locationRequest;
    setState(() {
      _locating = true;
      _locationFailure = null;
      _userLocation = null;
    });
    try {
      final position = await _location.locate(
        isActive: () => mounted && _foreground && request == _locationRequest,
      );
      if (!mounted || request != _locationRequest) return;
      setState(() {
        _userLocation = position;
        _locationFocus++;
        _focusRestaurantId = null;
        _clearInvalidSelection();
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final mapContext = _mapKey.currentContext;
        if (mounted && mapContext != null) {
          Scrollable.ensureVisible(
            mapContext,
            alignment: .25,
            duration: const Duration(milliseconds: 250),
          );
        }
      });
    } on DeviceLocationFailure catch (error) {
      if (!mounted || request != _locationRequest) return;
      setState(() {
        _locationFailure = error;
        _userLocation = null;
      });
    } finally {
      if (mounted && request == _locationRequest) {
        setState(() => _locating = false);
      }
    }
  }

  Future<void> _openLocationSettings() async {
    final problem = _locationFailure?.problem;
    if (problem == null) return;
    final opened = await _location.openSettings(problem);
    if (!mounted) return;
    showSnack(
      context,
      opened
          ? 'Setelah kembali, ketuk Lokasi Saya untuk mencoba lagi.'
          : 'Pengaturan tidak dapat dibuka. Buka pengaturan lokasi perangkat secara manual.',
      type: SnackType.warning,
    );
  }

  Future<void> _editFilters() async {
    FocusScope.of(context).unfocus();
    final filters = await showModalBottomSheet<LocationMapFilters>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => LocationFilterSheet(
        filters: _filters,
        hasLocation: _userLocation != null,
      ),
    );
    if (!mounted || filters == null) return;
    setState(() {
      _filters = filters.withQuery(_search.text);
      _selectionNotice = null;
      _clearInvalidSelection();
    });
    if (_filters.radiusNeedsLocation(_userLocation)) await _locate();
  }

  void _resetFilters() {
    setState(() {
      _search.clear();
      _filters = const LocationMapFilters();
      _selectionNotice = null;
    });
  }

  Widget _locationAndFilters() {
    final needsLocation = _filters.radiusNeedsLocation(_userLocation);
    final problem = _locationFailure?.problem;
    final summary = [
      if (_filters.radiusKm != null) 'Radius ${_filters.radiusKm} km',
      if (_filters.maximumPrice != null)
        'Maks. ${mapRupiah(_filters.maximumPrice!)}',
      if (_filters.availableOnly) 'Tersedia sekarang',
    ].join(' · ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            FilledButton.icon(
              key: const ValueKey('my-location'),
              onPressed: _locating ? null : _locate,
              style: FilledButton.styleFrom(
                backgroundColor: kPrimaryGreen,
                foregroundColor: Colors.white,
              ),
              icon: const Icon(Icons.my_location),
              label: const Text('Lokasi Saya'),
            ),
            OutlinedButton.icon(
              key: const ValueKey('open-map-filters'),
              onPressed: _editFilters,
              icon: const Icon(Icons.tune),
              label: Text(
                _filters.optionCount == 0
                    ? 'Filter'
                    : 'Filter (${_filters.optionCount})',
              ),
            ),
            TextButton(
              key: const ValueKey('reset-map-filters'),
              onPressed: _filters.isActive ? _resetFilters : null,
              child: const Text('Reset Filter'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Semantics(
          liveRegion: true,
          child: Text(
            _locating
                ? 'Sedang mengambil lokasi…'
                : _locationFailure?.message ??
                      (_userLocation == null
                          ? 'Lokasi belum diaktifkan. Peta dapat dijelajahi tanpa GPS.'
                          : 'Lokasi berhasil diperoleh. Ketuk Lokasi Saya untuk memperbarui.'),
            key: const ValueKey('gps-status'),
          ),
        ),
        if (problem == LocationProblem.deniedForever ||
            problem == LocationProblem.serviceDisabled)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              key: const ValueKey('location-settings'),
              onPressed: _openLocationSettings,
              child: Text(
                problem == LocationProblem.serviceDisabled
                    ? 'Buka pengaturan lokasi'
                    : 'Buka pengaturan aplikasi',
              ),
            ),
          ),
        if (summary.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(summary, key: const ValueKey('filter-summary')),
          ),
        if (needsLocation)
          const Padding(
            padding: EdgeInsets.only(top: 8),
            child: Text(
              'Radius belum diterapkan: lokasi pengguna diperlukan. '
              'Hasil hanya mengikuti filter lainnya.',
              key: ValueKey('radius-needs-location'),
            ),
          ),
        if (_selectionNotice != null)
          Text(_selectionNotice!, key: const ValueKey('selection-cleared')),
        const SizedBox(height: 8),
      ],
    );
  }

  RestaurantLocation? get _selected {
    for (final restaurant in _visible) {
      if (restaurant.id == _selectedId) return restaurant;
    }
    return null;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_service != null) return;
    _service =
        widget.service ?? LocationMapService(context.read<CookieRequest>());
    _loadRestaurants();
    _loadFood();
  }

  Future<void> _loadRestaurants() async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await _service!.fetchRestaurants();
      if (!mounted) return;
      setState(() {
        _result = result;
        _resolveTarget();
        _clearInvalidSelection();
      });
    } on LocationMapException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _searchChanged() {
    setState(() {
      _filters = _filters.withQuery(_search.text);
      _selectionNotice = null;
      _clearInvalidSelection();
    });
  }

  void _select(RestaurantLocation restaurant) {
    FocusScope.of(context).unfocus();
    setState(() {
      _selectedId = restaurant.id;
      _selectionNotice = null;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final cardContext = _cardKey.currentContext;
      if (mounted && cardContext != null) {
        Scrollable.ensureVisible(
          cardContext,
          alignment: 1,
          duration: const Duration(milliseconds: 250),
        );
      }
    });
  }

  Future<void> _navigate(RestaurantLocation restaurant) async {
    setState(() => _navigating = true);
    final opened = await _navigation.openDirections(restaurant);
    if (!mounted) return;
    setState(() => _navigating = false);
    if (!opened) {
      showSnack(context, 'Navigasi tidak dapat dibuka. Silakan coba lagi.');
    }
  }

  Future<void> _openAttribution() async {
    final opened = await _navigation.openAttribution();
    if (!mounted) return;
    if (!opened) showSnack(context, 'Tautan OpenStreetMap tidak dapat dibuka.');
  }

  @override
  void dispose() {
    _locationRequest++;
    WidgetsBinding.instance.removeObserver(this);
    _pickupTimer?.cancel();
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final matches = _matches;
    final visible = matches.map((match) => match.restaurant).toList();
    final selectedMatches = matches.where(
      (match) => match.restaurant.id == _selectedId,
    );
    final selectedMatch = selectedMatches.isEmpty
        ? null
        : selectedMatches.first;
    final selected = selectedMatch?.restaurant;
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              decoration: const BoxDecoration(
                color: kHeaderDarkGreen,
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(24),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Jelajahi restoran',
                    style: textTheme.titleLarge?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Pilih pin untuk melihat stok dan petunjuk arah.',
                    style: TextStyle(color: Colors.white),
                  ),
                  const SizedBox(height: 20),
                  TextField(
                    key: const ValueKey('restaurant-search'),
                    controller: _search,
                    onChanged: (_) => _searchChanged(),
                    onSubmitted: (_) => FocusScope.of(context).unfocus(),
                    textInputAction: TextInputAction.search,
                    style: textTheme.bodyMedium?.copyWith(
                      color: kHeaderDarkGreen,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Cari restoran atau makanan...',
                      filled: true,
                      fillColor: Colors.white,
                      prefixIcon: const Icon(
                        Icons.search,
                        color: kPrimaryGreen,
                      ),
                      suffixIcon: _search.text.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Hapus pencarian',
                              icon: const Icon(
                                Icons.close,
                                color: kPrimaryGreen,
                              ),
                              onPressed: () {
                                _search.clear();
                                _searchChanged();
                              },
                            ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _locationAndFilters(),
                  _foodStatus(),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          _result == null
                              ? 'Lokasi restoran'
                              : '${visible.length} restoran ditampilkan',
                          style: textTheme.titleMedium?.copyWith(
                            color: kHeaderDarkGreen,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Perbarui restoran',
                        onPressed: _loading || _foodLoading
                            ? null
                            : _refreshAll,
                        icon: const Icon(Icons.refresh, color: kPrimaryGreen),
                      ),
                    ],
                  ),
                  if (_loading)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 24),
                      child: Column(
                        children: [
                          CircularProgressIndicator(),
                          SizedBox(height: 12),
                          Text('Memuat restoran…'),
                        ],
                      ),
                    ),
                  if (_error != null) ...[
                    Text(_error!, key: const ValueKey('map-error')),
                    if (_result != null)
                      const Text('Data sebelumnya masih ditampilkan.'),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: OutlinedButton(
                        onPressed: _loading ? null : _loadRestaurants,
                        child: const Text('Coba lagi'),
                      ),
                    ),
                  ],
                  if (_result != null) ...[
                    if (_result!.skippedCount > 0)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Text(
                          '${_result!.skippedCount} data restoran tidak dapat '
                          'ditampilkan karena tidak valid atau duplikat.',
                        ),
                      ),
                    if (_result!.restaurants.isEmpty)
                      const Text('Belum ada restoran dengan lokasi yang valid.')
                    else if (visible.isEmpty)
                      Text(
                        _filters.optionCount == 0
                            ? 'Tidak ada restoran yang cocok dengan pencarian.'
                            : 'Tidak ada restoran yang cocok dengan filter.',
                      ),
                  ],
                  if (visible.isNotEmpty || _userLocation != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      key: _mapKey,
                      child: RestaurantMap(
                        restaurants: visible,
                        selectedId: _selectedId,
                        userLocation: _userLocation,
                        locationFocus: _locationFocus,
                        focusRestaurantId: _focusRestaurantId,
                        onSelected: _select,
                        onAttribution: _openAttribution,
                        tileProvider: widget.tileProvider,
                      ),
                    ),
                    if (selected != null)
                      Container(
                        key: _cardKey,
                        child: RestaurantMapCard(
                          restaurant: selected,
                          distanceKm: _userLocation == null
                              ? null
                              : restaurantDistanceKm(_userLocation!, selected),
                          navigating: _navigating,
                          onNavigate: () => _navigate(selected),
                          onOpenFood: () => _openFood(selected),
                          openingFood: _openingFood,
                          matchingBoxes: selectedMatch!.boxes,
                          nameMatches: selectedMatch.nameMatches,
                        ),
                      )
                    else if (visible.isNotEmpty)
                      const Text('Ketuk pin restoran untuk melihat detail.'),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
