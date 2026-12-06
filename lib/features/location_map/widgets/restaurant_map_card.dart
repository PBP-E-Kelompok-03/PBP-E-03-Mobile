import 'package:flutter/material.dart';

import '../../../config.dart';
import '../models/restaurant_location.dart';
import '../logic/location_map_format.dart';

class RestaurantMapCard extends StatelessWidget {
  const RestaurantMapCard({
    super.key,
    required this.restaurant,
    required this.onNavigate,
    required this.navigating,
    this.distanceKm,
  });

  final RestaurantLocation restaurant;
  final VoidCallback onNavigate;
  final bool navigating;
  final double? distanceKm;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Card(
      key: const ValueKey('selected-restaurant-card'),
      elevation: 0,
      margin: EdgeInsets.zero,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: kGreen.withAlpha(50)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              restaurant.name,
              style: textTheme.titleLarge?.copyWith(
                color: kDarkGreen,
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
                  color: (restaurant.availableNow ? kGreen : kOrange).withAlpha(
                    25,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  restaurant.availabilityLabel,
                  style: textTheme.labelLarge?.copyWith(color: kDarkGreen),
                ),
              ),
            ),
            if (restaurant.minimumPrice != null) ...[
              const SizedBox(height: 12),
              Text(
                'Mulai ${mapRupiah(restaurant.minimumPrice!)}',
                style: textTheme.titleMedium?.copyWith(
                  color: kGreen,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: navigating ? null : onNavigate,
              style: FilledButton.styleFrom(
                backgroundColor: kGreen,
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
