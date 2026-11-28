import 'package:flutter/material.dart';

import '../config.dart';
import '../models/order.dart';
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
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: selected ? kGreen : Colors.transparent, width: 2),
      ),
      child: ListTile(
        title: Text(order.namaPaket),
        subtitle: Text('${order.restoran} - ${order.jumlah} box\n${rupiah(order.total)}'),
        isThreeLine: true,
        trailing: StatusChip(status: order.status),
        onTap: onTap,
      ),
    );
  }
}
