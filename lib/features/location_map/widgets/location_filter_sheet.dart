import 'package:flutter/material.dart';

import '../../../config.dart';
import '../logic/location_map_filters.dart';
import '../logic/location_map_format.dart';

class LocationFilterSheet extends StatefulWidget {
  const LocationFilterSheet({
    super.key,
    required this.filters,
    required this.hasLocation,
  });
  final LocationMapFilters filters;
  final bool hasLocation;

  @override
  State<LocationFilterSheet> createState() => _LocationFilterSheetState();
}

class _LocationFilterSheetState extends State<LocationFilterSheet> {
  late int? _radius = widget.filters.radiusKm;
  late int? _price = widget.filters.maximumPrice;
  late bool _available = widget.filters.availableOnly;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          20,
          12,
          20,
          20 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('Filter restoran', style: textTheme.titleLarge),
                ),
                IconButton(
                  tooltip: 'Tutup filter',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text('Radius dari lokasi Anda', style: textTheme.titleMedium),
            const Text('Jarak garis lurus, bukan jarak berkendara.'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final radius in LocationMapFilters.radii)
                  ChoiceChip(
                    key: ValueKey('radius-${radius ?? 'all'}'),
                    label: Text(radius == null ? 'Semua' : '$radius km'),
                    selected: _radius == radius,
                    onSelected: (_) => setState(() => _radius = radius),
                  ),
              ],
            ),
            if (!widget.hasLocation) ...[
              const SizedBox(height: 8),
              const Text(
                'Radius membutuhkan lokasi. Saat diterapkan, Anda akan diminta '
                'mengizinkan lokasi jika belum diberikan.',
              ),
            ],
            const SizedBox(height: 20),
            Text('Batas harga', style: textTheme.titleMedium),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final price in LocationMapFilters.prices)
                  ChoiceChip(
                    key: ValueKey('price-${price ?? 'all'}'),
                    label: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: MediaQuery.sizeOf(context).width - 96,
                      ),
                      child: Text(
                        price == null
                            ? 'Semua harga'
                            : 'Maksimal ${mapRupiah(price)}',
                      ),
                    ),
                    selected: _price == price,
                    onSelected: (_) => setState(() => _price = price),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            SwitchListTile(
              key: const ValueKey('available-only'),
              contentPadding: EdgeInsets.zero,
              title: const Text('Tersedia sekarang'),
              subtitle: const Text(
                'Mengikuti ketersediaan dan waktu pickup saat ini.',
              ),
              value: _available,
              onChanged: (value) => setState(() => _available = value),
            ),
            const SizedBox(height: 12),
            const Text(
              'Saat mencari makanan, harga, stok, dan waktu pickup diperiksa '
              'pada paket yang sama. Tanpa kata kunci, harga mengikuti harga '
              'minimum restoran.',
            ),
            const SizedBox(height: 20),
            FilledButton(
              key: const ValueKey('apply-map-filters'),
              style: FilledButton.styleFrom(
                backgroundColor: kPrimaryGreen,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(
                context,
                LocationMapFilters(
                  query: widget.filters.query,
                  radiusKm: _radius,
                  maximumPrice: _price,
                  availableOnly: _available,
                ),
              ),
              child: const Text('Terapkan Filter'),
            ),
          ],
        ),
      ),
    );
  }
}
