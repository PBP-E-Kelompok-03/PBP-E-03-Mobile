import 'package:flutter/material.dart';

import '../../../config.dart';
import '../../../models/box.dart';
import '../models/restaurant_location.dart';
import '../logic/location_map_format.dart';

class RestaurantMapCard extends StatelessWidget {
  const RestaurantMapCard({
    super.key,
    required this.restaurant,
    required this.onNavigate,
    required this.navigating,
    this.distanceKm,
    this.onOpenFood,
    this.openingFood = false,
    this.matchingBoxes = const [],
    this.nameMatches = false,
  });

  final RestaurantLocation restaurant;
  final VoidCallback onNavigate;
  final bool navigating;
  final double? distanceKm;
  final VoidCallback? onOpenFood;
  final bool openingFood;
  final List<Box> matchingBoxes;
  final bool nameMatches;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final displayedPrice = matchingBoxes.isEmpty
        ? restaurant.minimumPrice
        : matchingBoxes
              .map((box) => box.hargaDiskon)
              .reduce((first, second) => first < second ? first : second);
    return Card(
      key: const ValueKey('selected-restaurant-card'),
      elevation: 0,
      margin: EdgeInsets.zero,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: kPrimaryGreen.withAlpha(50)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              restaurant.name,
              style: textTheme.titleLarge?.copyWith(
                color: kHeaderDarkGreen,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(restaurant.address),
            if (distanceKm != null) ...[
              const SizedBox(height: 8),
              Text(
                '${mapDistance(distanceKm!)} · jarak garis lurus',
                key: const ValueKey('restaurant-distance'),
              ),
            ],
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerLeft,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: (restaurant.availableNow ? kPrimaryGreen : kOrange)
                      .withAlpha(25),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  restaurant.availabilityLabel,
                  style: textTheme.labelLarge?.copyWith(
                    color: kHeaderDarkGreen,
                  ),
                ),
              ),
            ),
            if (displayedPrice != null) ...[
              const SizedBox(height: 12),
              Text(
                'Mulai ${mapRupiah(displayedPrice)}',
                style: textTheme.titleMedium?.copyWith(
                  color: kPrimaryGreen,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
            if (matchingBoxes.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                nameMatches ? 'Paket sesuai filter:' : 'Makanan yang cocok:',
                style: textTheme.titleSmall,
              ),
              for (final box in matchingBoxes.take(3))
                Padding(
                  key: ValueKey('matching-box-${box.id}'),
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    '${box.namaPaket} · ${mapRupiah(box.hargaDiskon)}'
                    ' · stok ${box.stok}',
                  ),
                ),
              if (matchingBoxes.length > 3)
                Text('+${matchingBoxes.length - 3} paket cocok lainnya'),
            ] else if (nameMatches)
              const Padding(
                padding: EdgeInsets.only(top: 12),
                child: Text('Cocok dengan nama restoran.'),
              ),
            if (onOpenFood != null) ...[
              const SizedBox(height: 16),
              FilledButton.icon(
                key: const ValueKey('open-restaurant-food'),
                onPressed: openingFood ? null : onOpenFood,
                style: FilledButton.styleFrom(
                  backgroundColor: kAccentMint,
                  foregroundColor: kHeaderDarkGreen,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                ),
                icon: const Icon(Icons.restaurant_menu),
                label: Text(openingFood ? 'Membuka makanan…' : 'Lihat makanan'),
              ),
            ],
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: navigating ? null : onNavigate,
              style: FilledButton.styleFrom(
                backgroundColor: kPrimaryGreen,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
              ),
              icon: const Icon(Icons.directions),
              label: Text(
                navigating ? 'Membuka navigasi…' : 'Arahkan ke Lokasi',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
