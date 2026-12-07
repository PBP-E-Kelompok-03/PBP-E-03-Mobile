import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../config.dart';
import '../models/order.dart';
import '../providers/order_provider.dart';
import '../widgets/confirm_dialog.dart';
import '../widgets/order_timeline.dart';
import '../widgets/status_chip.dart';
import '../widgets/voucher_card.dart';
import 'review_page.dart';

class OrderDetailPage extends StatefulWidget {
  final Order order;

  /// True saat ditampilkan sebagai panel di samping daftar (layout tablet),
  /// jadi tidak ada tombol kembali di AppBar.
  final bool embedded;

  const OrderDetailPage(
      {super.key, required this.order, this.embedded = false});

  @override
  State<OrderDetailPage> createState() => _OrderDetailPageState();
}

class _OrderDetailPageState extends State<OrderDetailPage> {
  final _kode = TextEditingController();

  // Status ketersediaan review.
  bool canReview = false;
  bool isCheckingReview = true;
  bool reviewCheckFailed = false;

  @override
  void initState() {
    super.initState();
    checkReviewable();
  }

  @override
  void dispose() {
    _kode.dispose();
    super.dispose();
  }

  // Mengecek pesanan yang boleh diberikan ulasan.
  Future<void> checkReviewable() async {
    final request = context.read<CookieRequest>();

    if (request.jsonData['role'] != 'buyer') {
      setState(() {
        isCheckingReview = false;
      });
      return;
    }

    setState(() {
      isCheckingReview = true;
      reviewCheckFailed = false;
      canReview = false;
    });

    try {
      final response = await request.get(
        '$baseUrl/api/review/reviews/reviewable/',
      );

      if (!mounted) return;

      if (response is! Map || response['orders'] is! List) {
        throw Exception('Data pesanan tidak valid');
      }

      final List orders = response['orders'];

      setState(() {
        canReview = orders.any(
          (item) => item['order_id'] == widget.order.id,
        );
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        canReview = false;
        reviewCheckFailed = true;
      });
    } finally {
      if (mounted) {
        setState(() {
          isCheckingReview = false;
        });
      }
    }
  }

// Membuka form review dan mengecek ulang setelah kembali.
  Future<void> openReview(Order order) async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => ReviewPage(order: order),
      ),
    );

    if (!mounted) return;

    if (result == true) {
      setState(() {
        canReview = false;
      });
    }

    await checkReviewable();
  }

  Future<void> _action(Order order, String action,
      {Map<String, dynamic>? body}) async {
    final provider = context.read<OrderProvider>();
    final request = context.read<CookieRequest>();
    final result = await provider.perform(request, order, action, body: body);
    if (!mounted) return;
    showSnack(context, result.message,
        type: result.success ? SnackType.success : SnackType.error);
  }

  Future<void> _confirmAndRun(
    Order order,
    String action, {
    required String title,
    required String message,
    required String confirmLabel,
    Map<String, dynamic>? body,
  }) async {
    final ok = await showConfirmDialog(
      context,
      title: title,
      message: message,
      confirmLabel: confirmLabel,
    );
    if (!ok || !mounted) return;
    await _action(order, action, body: body);
  }

  void _complete(Order order) {
    final kode = _kode.text.trim().toUpperCase();
    if (kode.isEmpty) {
      showSnack(context, 'Kode pickup wajib diisi.', type: SnackType.warning);
      return;
    }
    _confirmAndRun(
      order,
      'complete',
      title: 'Selesaikan pesanan?',
      message: 'Pastikan kode $kode sama dengan yang ditunjukkan pembeli.',
      confirmLabel: 'Selesaikan',
      body: {'kode_pickup': kode},
    );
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
        automaticallyImplyLeading: !widget.embedded,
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
          Row(
            children: [
              Expanded(
                child: Text(order.namaPaket,
                    style: const TextStyle(
                        fontSize: 22, fontWeight: FontWeight.bold)),
              ),
              StatusChip(status: status),
            ],
          ),
          const SizedBox(height: 4),
          Text('${order.restoran} - ${order.alamat}'),
          const SizedBox(height: 20),
          OrderTimeline(status: status),
          const SizedBox(height: 20),
          Text('Pembeli: ${order.pembeli}'),
          Text('Jumlah: ${order.jumlah} box'),
          Text('Total: ${rupiah(order.total)}'),
          Text(
              'Berlaku sampai: ${order.kedaluwarsaPada.toString().substring(0, 16)}'),
          const SizedBox(height: 16),
          if (isBuyer)
            VoucherCard(code: order.kodePickup, restoran: order.restoran),
          const SizedBox(height: 16),
          if (isBuyer && status == 'pending')
            OutlinedButton(
              onPressed: busy
                  ? null
                  : () => _confirmAndRun(
                        order,
                        'cancel',
                        title: 'Batalkan pesanan?',
                        message: 'Pesanan ini akan dibatalkan.',
                        confirmLabel: 'Batalkan',
                      ),
              child: const Text('Batalkan Pesanan'),
            ),
          if (!isBuyer && status == 'pending')
            FilledButton(
              onPressed: busy ? null : () => _action(order, 'confirm'),
              child: const Text('Terima Pesanan'),
            ),
          if (!isBuyer && (status == 'pending' || status == 'confirmed'))
            OutlinedButton(
              onPressed: busy
                  ? null
                  : () => _confirmAndRun(
                        order,
                        'reject',
                        title: 'Tolak pesanan?',
                        message: 'Pesanan ini akan ditolak.',
                        confirmLabel: 'Tolak',
                      ),
              child: const Text('Tolak Pesanan'),
            ),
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
              child: const Text('Selesaikan Pesanan'),
            ),
          ],
          // Ulasan hanya dapat diberikan setelah pesanan selesai.
          if (isBuyer && status == 'completed') ...[
            const SizedBox(height: 16),
            if (isCheckingReview)
              const Center(
                child: CircularProgressIndicator(),
              )
            else if (reviewCheckFailed)
              OutlinedButton(
                onPressed: checkReviewable,
                child: const Text('Coba lagi'),
              )
            else if (canReview)
              FilledButton(
                onPressed: busy ? null : () => openReview(order),
                style: FilledButton.styleFrom(
                  backgroundColor: kPrimaryGreen,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Kasih Ulasan'),
              )
            else
              const Text(
                'Pesanan tidak dapat diulas lagi.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: kPrimaryGreen,
                ),
              ),
          ],
        ],
      ),
    );
  }
}
