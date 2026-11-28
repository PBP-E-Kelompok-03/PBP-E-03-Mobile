import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../config.dart';
import '../models/box.dart';
import '../models/order.dart';
import '../providers/order_provider.dart';
import 'order_detail.dart';

class CheckoutPage extends StatefulWidget {
  final Box box;

  const CheckoutPage({super.key, required this.box});

  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  static const _maxPerOrder = 3;
  int _jumlah = 1;
  bool _loading = false;

  int get _maxQty => widget.box.stok < _maxPerOrder ? widget.box.stok : _maxPerOrder;

  Future<void> _submit(CookieRequest request) async {
    if (_loading) return;
    setState(() => _loading = true);
    try {
      final response = await request.postJson(
        '$baseUrl/api/order/orders/',
        jsonEncode({'box_id': widget.box.id, 'jumlah': _jumlah}),
      );
      if (!mounted) return;
      if (response['id'] == null) {
        showSnack(context, errorMessage(response));
        return;
      }
      final order = Order.fromJson(Map<String, dynamic>.from(response as Map));
      context.read<OrderProvider>().upsert(order);
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => OrderDetailPage(order: order)),
      );
    } catch (_) {
      if (mounted) showSnack(context, 'Tidak dapat terhubung ke server. Coba lagi.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final request = context.watch<CookieRequest>();
    final box = widget.box;
    return Scaffold(
      appBar: AppBar(title: const Text('Checkout')),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(box.namaPaket, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                    Text('${box.restoran} - ${box.alamat}'),
                    const SizedBox(height: 16),
                    Text('Harga normal: ${rupiah(box.hargaNormal)}',
                        style: const TextStyle(decoration: TextDecoration.lineThrough)),
                    Text('Harga diskon: ${rupiah(box.hargaDiskon)}'),
                    Text('Stok tersisa: ${box.stok}'),
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        const Text('Jumlah'),
                        IconButton(
                          icon: const Icon(Icons.remove),
                          onPressed: _jumlah > 1 ? () => setState(() => _jumlah--) : null,
                        ),
                        Text('$_jumlah', style: const TextStyle(fontSize: 18)),
                        IconButton(
                          icon: const Icon(Icons.add),
                          onPressed: _jumlah < _maxQty ? () => setState(() => _jumlah++) : null,
                        ),
                        const Text('(maks. $_maxPerOrder)'),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text('Total: ${rupiah(box.hargaDiskon * _jumlah)}',
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _maxQty < 1 || _loading ? null : () => _submit(request),
                  child: _loading
                      ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                      : Text(_maxQty < 1 ? 'Stok habis' : 'Pesan Sekarang'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
