import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../config.dart';
import '../models/box.dart';
import '../models/order.dart';
import '../providers/order_provider.dart';
import 'order_detail.dart';

/// Checkout tiga langkah: pilih jumlah, periksa ringkasan, lalu konfirmasi.
/// Tombol kembali di sistem mundur satu langkah dulu sebelum keluar halaman.
class CheckoutPage extends StatefulWidget {
  final Box box;

  const CheckoutPage({super.key, required this.box});

  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  static const _maxPerOrder = 3;
  static const _lastStep = 2;

  int _step = 0;
  int _jumlah = 1;
  bool _loading = false;

  int get _maxQty => widget.box.stok < _maxPerOrder ? widget.box.stok : _maxPerOrder;

  num get _total => widget.box.hargaDiskon * _jumlah;

  void _next() {
    if (_step < _lastStep) setState(() => _step++);
  }

  void _back() {
    if (_step > 0 && !_loading) setState(() => _step--);
  }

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

  Widget _quantityStep() {
    final box = widget.box;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(box.namaPaket, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        Text('${box.restoran} - ${box.alamat}'),
        const SizedBox(height: 12),
        Text('Harga normal: ${rupiah(box.hargaNormal)}',
            style: const TextStyle(decoration: TextDecoration.lineThrough)),
        Text('Harga diskon: ${rupiah(box.hargaDiskon)}'),
        Text('Stok tersisa: ${box.stok}'),
        const SizedBox(height: 12),
        Row(
          children: [
            const Text('Jumlah'),
            IconButton(
              icon: const Icon(Icons.remove),
              tooltip: 'Kurangi',
              onPressed: _jumlah > 1 ? () => setState(() => _jumlah--) : null,
            ),
            Text('$_jumlah', style: const TextStyle(fontSize: 18)),
            IconButton(
              icon: const Icon(Icons.add),
              tooltip: 'Tambah',
              onPressed: _jumlah < _maxQty ? () => setState(() => _jumlah++) : null,
            ),
            const Text('(maks. $_maxPerOrder)'),
          ],
        ),
      ],
    );
  }

  Widget _row(String label, String value, {bool bold = false}) {
    final style = TextStyle(fontWeight: bold ? FontWeight.bold : FontWeight.normal);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: style),
          Flexible(child: Text(value, style: style, textAlign: TextAlign.end)),
        ],
      ),
    );
  }

  Widget _summaryStep() {
    final box = widget.box;
    return Column(
      children: [
        _row('Paket', box.namaPaket),
        _row('Restoran', box.restoran),
        _row('Harga satuan', rupiah(box.hargaDiskon)),
        _row('Jumlah', '$_jumlah box'),
        const Divider(),
        _row('Total', rupiah(_total), bold: true),
      ],
    );
  }

  Widget _confirmStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Pesan $_jumlah box ${widget.box.namaPaket} seharga ${rupiah(_total)}?'),
        const SizedBox(height: 8),
        const Text(
          'Setelah dipesan, kamu mendapat kode pickup. Tunjukkan kode itu ke '
          'restoran saat mengambil pesanan sebelum waktunya habis.',
        ),
      ],
    );
  }

  Widget _controls(BuildContext context, ControlsDetails details, CookieRequest request) {
    final isLast = _step == _lastStep;
    final soldOut = _maxQty < 1;
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Row(
        children: [
          FilledButton(
            onPressed: soldOut || _loading ? null : (isLast ? () => _submit(request) : _next),
            child: _loading
                ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                : Text(soldOut ? 'Stok habis' : (isLast ? 'Pesan Sekarang' : 'Lanjut')),
          ),
          const SizedBox(width: 8),
          if (_step > 0)
            TextButton(onPressed: _loading ? null : _back, child: const Text('Kembali')),
        ],
      ),
    );
  }

  StepState _stateOf(int index) {
    if (_step > index) return StepState.complete;
    return _step == index ? StepState.editing : StepState.indexed;
  }

  @override
  Widget build(BuildContext context) {
    final request = context.watch<CookieRequest>();
    return PopScope(
      canPop: _step == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('Checkout')),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Stepper(
                currentStep: _step,
                type: StepperType.vertical,
                controlsBuilder: (context, details) => _controls(context, details, request),
                steps: [
                  Step(
                    title: const Text('Jumlah'),
                    state: _stateOf(0),
                    isActive: _step >= 0,
                    content: _quantityStep(),
                  ),
                  Step(
                    title: const Text('Ringkasan'),
                    state: _stateOf(1),
                    isActive: _step >= 1,
                    content: _summaryStep(),
                  ),
                  Step(
                    title: const Text('Konfirmasi'),
                    state: _stateOf(2),
                    isActive: _step >= 2,
                    content: _confirmStep(),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
