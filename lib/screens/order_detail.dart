import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../config.dart';
import '../models/order.dart';
import '../providers/order_provider.dart';
import 'review_page.dart';

class OrderDetailPage extends StatefulWidget {
  final Order order;

  const OrderDetailPage({super.key, required this.order});

  @override
  State<OrderDetailPage> createState() => _OrderDetailPageState();
}

class _OrderDetailPageState extends State<OrderDetailPage> {
  final _kode = TextEditingController();

  @override
  void dispose() {
    _kode.dispose();
    super.dispose();
  }

  Future<void> _action(Order order, String action, {Map<String, dynamic>? body}) async {
    final provider = context.read<OrderProvider>();
    final request = context.read<CookieRequest>();
    final result = await provider.perform(request, order, action, body: body);
    if (!mounted) return;
    showSnack(context, result.message);
  }

  void _complete(Order order) {
    final kode = _kode.text.trim().toUpperCase();
    if (kode.isEmpty) {
      showSnack(context, 'Kode pickup wajib diisi.');
      return;
    }
    _action(order, 'complete', body: {'kode_pickup': kode});
  }

  @override
  Widget build(BuildContext context) {
    final request = context.watch<CookieRequest>();
    final provider = context.watch<OrderProvider>();
    final order = provider.byId(widget.order.id) ?? widget.order;
    final status = order.status;
    final busy = provider.isBusy(order.id);
    final isBuyer = request.jsonData['role'] == 'buyer';
    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Pesanan'),
        bottom: busy
            ? const PreferredSize(
                preferredSize: Size.fromHeight(3),
                child: LinearProgressIndicator(minHeight: 3),
              )
            : null,
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(order.namaPaket,
              style:
                  const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          Text('${order.restoran} - ${order.alamat}'),
          const SizedBox(height: 16),
          Text('Pembeli: ${order.pembeli}'),
          Text('Jumlah: ${order.jumlah} box'),
          Text('Total: ${rupiah(order.total)}'),
          Text('Berlaku sampai: ${order.kedaluwarsaPada.toString().substring(0, 16)}'),
          Text(
            'Status: ${statusLabel(status)}',
            style: TextStyle(color: statusColor(status), fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          if (isBuyer)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    const Text('Kode Pickup'),
                    Text(order.kodePickup,
                        style: const TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 4)),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 16),
          if (isBuyer && status == 'pending')
            OutlinedButton(
                onPressed: busy ? null : () => _action(order, 'cancel'),
                child: const Text('Batalkan Pesanan')),
          if (!isBuyer && status == 'pending')
            FilledButton(
                onPressed: busy ? null : () => _action(order, 'confirm'),
                child: const Text('Terima Pesanan')),
          if (!isBuyer && (status == 'pending' || status == 'confirmed'))
            OutlinedButton(
                onPressed: busy ? null : () => _action(order, 'reject'),
                child: const Text('Tolak Pesanan')),
          if (!isBuyer && status == 'confirmed') ...[
            const SizedBox(height: 16),
            TextField(
              controller: _kode,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(
                  labelText: 'Kode pickup pembeli',
                  border: OutlineInputBorder()),
            ),
            const SizedBox(height: 8),
            FilledButton(
                onPressed: busy ? null : () => _complete(order),
                child: const Text('Selesaikan Pesanan')),
          ],
          if (isBuyer && status == 'completed')
            FilledButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ReviewPage(orderId: order.id),
                  ),
                );
              },
              child: const Text('Beri Ulasan'),
            ),
        ],
      ),
    );
  }
}
