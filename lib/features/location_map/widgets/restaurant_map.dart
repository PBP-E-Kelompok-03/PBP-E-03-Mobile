import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../config.dart';
import '../models/restaurant_location.dart';
import '../logic/location_map_filters.dart';
import '../logic/location_map_format.dart';

class RestaurantMap extends StatefulWidget {
  const RestaurantMap({
    super.key,
    required this.restaurants,
    required this.selectedId,
    required this.onSelected,
    required this.onAttribution,
    this.tileProvider,
    this.userLocation,
    this.locationFocus = 0,
    this.focusRestaurantId,
  });

  final List<RestaurantLocation> restaurants;
  final int? selectedId;
  final LatLng? userLocation;
  final int locationFocus;
  final int? focusRestaurantId;
  final ValueChanged<RestaurantLocation> onSelected;
  final VoidCallback onAttribution;

  /// Allows offline tests to exercise real map gestures and markers.
  final TileProvider? tileProvider;

  @override
  State<RestaurantMap> createState() => _RestaurantMapState();
}

class _RestaurantMapState extends State<RestaurantMap> {
  final _controller = MapController();
  late final TileProvider _tiles =
      widget.tileProvider ??
      NetworkTileProvider(
        headers: kIsWeb
            ? {}
            : {'User-Agent': 'DibuangSayangMobile/1.0 (PBP-E-03; LocationMap)'},
      );
  bool _tileFailed = false;

  LatLng? get _restaurantFocus {
    for (final restaurant in widget.restaurants) {
      if (restaurant.id == widget.focusRestaurantId) {
        return LatLng(restaurant.latitude, restaurant.longitude);
      }
    }
    return null;
  }

  CameraFit get _fit => CameraFit.coordinates(
    coordinates: [
      for (final restaurant in widget.restaurants)
        LatLng(restaurant.latitude, restaurant.longitude),
      if (widget.userLocation != null) widget.userLocation!,
    ],
    padding: const EdgeInsets.all(56),
    maxZoom: 15,
    minZoom: 2,
  );

  @override
  void didUpdateWidget(covariant RestaurantMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    final previous = oldWidget.restaurants
        .map((r) => (r.id, r.latitude, r.longitude))
        .toList();
    final current = widget.restaurants
        .map((r) => (r.id, r.latitude, r.longitude))
        .toList();
    final focusUser =
        oldWidget.locationFocus != widget.locationFocus &&
        widget.userLocation != null;
    final focusRestaurant =
        oldWidget.focusRestaurantId != widget.focusRestaurantId &&
        _restaurantFocus != null;
    if (focusUser ||
        focusRestaurant ||
        !listEquals(previous, current) ||
        oldWidget.userLocation != widget.userLocation) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (focusUser && widget.userLocation != null) {
          _controller.move(widget.userLocation!, 15);
        } else if (focusRestaurant && _restaurantFocus != null) {
          _controller.move(_restaurantFocus!, 15);
        } else {
          _controller.fitCamera(_fit);
        }
      });
    }
  }

  void _zoom(double delta) {
    final camera = _controller.camera;
    _controller.move(camera.center, (camera.zoom + delta).clamp(2.0, 19.0));
  }

  void _onTileError() {
    if (_tileFailed) return;
    Future.microtask(() {
      if (mounted && !_tileFailed) setState(() => _tileFailed = true);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    // TileLayer owns and disposes its TileProvider.
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final height = (MediaQuery.sizeOf(context).height * .5).clamp(240.0, 420.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: SizedBox(
            height: height,
            child: Stack(
              children: [
                FlutterMap(
                  mapController: _controller,
                  options: MapOptions(
                    initialCameraFit: _restaurantFocus != null
                        ? CameraFit.coordinates(
                            coordinates: [_restaurantFocus!],
                            maxZoom: 15,
                          )
                        : widget.userLocation != null &&
                              widget.locationFocus > 0
                        ? CameraFit.coordinates(
                            coordinates: [widget.userLocation!],
                            maxZoom: 15,
                          )
                        : _fit,
                    minZoom: 2,
                    maxZoom: 19,
                    backgroundColor: kBackground,
                    interactionOptions: const InteractionOptions(
                      flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                    ),
                  ),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'id.pbp.e03.dibuangsayang.mobile',
                      tileProvider: _tiles,
                      maxNativeZoom: 19,
                      panBuffer: 0,
                      // Keep flutter_map's HTTP-aware built-in cache enabled.
                      errorTileCallback: (_, __, ___) => _onTileError(),
                    ),
                    MarkerLayer(
                      markers: [
                        for (final restaurant in widget.restaurants)
                          Marker(
                            point: LatLng(
                              restaurant.latitude,
                              restaurant.longitude,
                            ),
                            width: 48,
                            height: 48,
                            child: IconButton(
                              key: ValueKey(
                                'restaurant-marker-${restaurant.id}',
                              ),
                              tooltip: widget.userLocation == null
                                  ? 'Pilih ${restaurant.name}'
                                  : 'Pilih ${restaurant.name} '
                                        '(${mapDistance(restaurantDistanceKm(widget.userLocation!, restaurant))})',
                              isSelected: restaurant.id == widget.selectedId,
                              style: IconButton.styleFrom(
                                backgroundColor:
                                    restaurant.id == widget.selectedId
                                    ? kHeaderDarkGreen
                                    : Colors.white,
                                foregroundColor:
                                    restaurant.id == widget.selectedId
                                    ? Colors.white
                                    : restaurant.availableNow
                                    ? kPrimaryGreen
                                    : Colors.grey.shade700,
                                side: const BorderSide(color: kPrimaryGreen),
                              ),
                              icon: const Icon(Icons.location_on),
                              onPressed: () => widget.onSelected(restaurant),
                            ),
                          ),
                        if (widget.userLocation != null)
                          Marker(
                            point: widget.userLocation!,
                            width: 28,
                            height: 28,
                            child: IgnorePointer(
                              child: Semantics(
                                label: 'Lokasi Anda',
                                child: Container(
                                  key: const ValueKey('user-location-marker'),
                                  decoration: BoxDecoration(
                                    color: Colors.blue.shade700,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Colors.white,
                                      width: 3,
                                    ),
                                  ),
                                  child: const Icon(
                                    Icons.my_location,
                                    color: Colors.white,
                                    size: 18,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
                Positioned(
                  top: 8,
                  right: 8,
                  child: Material(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    child: Column(
                      children: [
                        IconButton(
                          tooltip: 'Perbesar peta',
                          onPressed: () => _zoom(1),
                          icon: const Icon(Icons.add),
                        ),
                        IconButton(
                          tooltip: 'Perkecil peta',
                          onPressed: () => _zoom(-1),
                          icon: const Icon(Icons.remove),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        // Always visible, including with large text; never behind a sheet.
        TextButton(
          onPressed: widget.onAttribution,
          child: const Text(
            '© OpenStreetMap contributors',
            textAlign: TextAlign.center,
          ),
        ),
        if (_tileFailed)
          const Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: Text(
              'Latar peta belum dapat dimuat. Pin restoran tetap dapat dipilih.',
            ),
          ),
      ],
    );
  }
}
