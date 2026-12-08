import 'package:flutter/material.dart';

import '../config.dart';
import '../models/box.dart';
import 'app_card.dart';
import 'food_image.dart';

/// Kartu satu surprise box: foto, sisa stok, harga, dan label hemat.
class BoxCard extends StatelessWidget {
  const BoxCard({super.key, required this.box, this.onTap, this.note});

  final Box box;
  final VoidCallback? onTap;

  /// Keterangan tambahan, misalnya status waktu pickup.
  final String? note;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Hero(
            tag: 'box-${box.id}',
            child: FoodImage(imageUrl: box.imageUrl, width: 92, height: 100),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  box.namaPaket,
                  style: const TextStyle(color: kInkDark, fontSize: 15, fontWeight: FontWeight.bold),
                ),
                Text(box.restoran, style: const TextStyle(color: kMutedText, fontSize: 12)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    PillLabel(
                      'Sisa ${box.stok} box',
                      color: box.stok <= 3 ? kBadgeOrange : kPrimaryGreen,
                      textColor: Colors.white,
                    ),
                    if (box.diskonPersen > 0) PillLabel('Hemat ${box.diskonPersen}%'),
                  ],
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      rupiah(box.hargaDiskon),
                      style: const TextStyle(color: kPrimaryGreen, fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    if (box.hargaNormal > box.hargaDiskon)
                      Text(
                        rupiah(box.hargaNormal),
                        style: const TextStyle(
                          color: kMutedText,
                          fontSize: 11,
                          decoration: TextDecoration.lineThrough,
                        ),
                      ),
                  ],
                ),
                if (note != null) Text(note!, style: const TextStyle(color: kMutedText, fontSize: 11)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
