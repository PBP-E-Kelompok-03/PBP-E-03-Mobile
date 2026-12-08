import 'package:flutter/material.dart';

import '../config.dart';
import '../models/order.dart';
import 'app_card.dart';
import 'status_chip.dart';

class OrderCard extends StatelessWidget {
  final Order order;
  final VoidCallback onTap;
  final bool selected;

  const OrderCard({
    super.key,
    required this.order,
    required this.onTap,
    this.selected = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: AppCard(
        onTap: onTap,
        selected: selected,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    order.namaPaket,
                    style: const TextStyle(color: kInkDark, fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(width: 8),
                StatusChip(status: order.status),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '${order.restoran} - ${order.jumlah} box',
              style: const TextStyle(color: kMutedText, fontSize: 12),
            ),
            const SizedBox(height: 6),
            Text(
              rupiah(order.total),
              style: const TextStyle(color: kPrimaryGreen, fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }
}
