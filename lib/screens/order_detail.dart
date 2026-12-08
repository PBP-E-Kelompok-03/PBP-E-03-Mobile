import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../config.dart';
import '../core/app_routes.dart';
import '../models/order.dart';
import '../providers/order_provider.dart';
import '../widgets/confirm_dialog.dart';
import '../widgets/order_timeline.dart';
import '../widgets/quantity_dialog.dart';
import '../widgets/status_chip.dart';
import '../widgets/ticket_card.dart';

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
    final result = await Navigator.pushNamed<bool>(context, AppRoutes.review, arguments: order);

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

  Future<void> _changeQuantity(Order order) async {
    final jumlah = await showQuantityDialog(context, initial: order.jumlah);
    if (jumlah == null || !mounted) return;
    final result = await context
        .read<OrderProvider>()
        .changeQuantity(context.read<CookieRequest>(), order, jumlah);
    if (!mounted) return;
    showSnack(context, result.message, type: result.success ? SnackType.success : SnackType.error);
  }

  Future<void> _delete(Order order) async {
    final ok = await showConfirmDialog(
      context,
      title: 'Hapus riwayat?',
      message: 'Pesanan ini akan dihapus permanen.',
      confirmLabel: 'Hapus',
    );
    if (!ok || !mounted) return;
    final provider = context.read<OrderProvider>();
    final request = context.read<CookieRequest>();
    final navigator = Navigator.of(context);
    final messengerContext = navigator.context;
    final result = await provider.delete(request, order);
    if (messengerContext.mounted) {
      showSnack(messengerContext, result.message,
          type: result.success ? SnackType.success : SnackType.error);
    }
    // Di layout tablet panelnya hilang sendiri karena pesanan sudah tidak ada.
    if (result.success && mounted && !widget.embedded) navigator.pop();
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
    // Server hanya mengirim kode pickup kepada pemilik pesanan.
    final isOwner = isBuyer && order.kodePickup.isNotEmpty;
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
          if (isOwner && (status == 'pending' || status == 'confirmed')) ...[
            const Text(
              'Reservasi berhasil',
              textAlign: TextAlign.center,
              style: TextStyle(color: kInkDark, fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const Text(
              'Tunjukkan kode ini ke kasir dan bayar tunai.',
              textAlign: TextAlign.center,
              style: TextStyle(color: kMutedText, fontSize: 12),
            ),
            const SizedBox(height: 16),
          ],
          Row(
            children: [
              Expanded(child: Text('Pembeli: ${order.pembeli}')),
              StatusChip(status: status),
            ],
          ),
          const SizedBox(height: 12),
          TicketCard(order: order, showCode: !isBuyer ? false : isOwner),
          const SizedBox(height: 16),
          OrderTimeline(status: status),
          const SizedBox(height: 16),
          if (isOwner && status == 'pending') ...[
            FilledButton.tonalIcon(
              onPressed: busy ? null : () => _changeQuantity(order),
              icon: const Icon(Icons.edit),
              label: const Text('Ubah Jumlah'),
            ),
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
          ],
          if (isOwner && (status == 'cancelled' || status == 'expired'))
            OutlinedButton.icon(
              onPressed: busy ? null : () => _delete(order),
              icon: const Icon(Icons.delete_outline),
              label: const Text('Hapus dari Riwayat'),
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
          if (isOwner && status == 'completed') ...[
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
          if (!widget.embedded)
            TextButton(
              onPressed: () => Navigator.of(context).popUntil((route) => route.isFirst),
              child: const Text('Kembali ke beranda'),
            ),
        ],
      ),
    );
  }
}
