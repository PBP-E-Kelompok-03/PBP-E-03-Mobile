import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../config.dart';
import '../core/app_routes.dart';
import '../models/box.dart';
import '../models/order.dart';
import '../providers/order_provider.dart';
import '../services/order_service.dart';
import '../widgets/app_card.dart';
import '../widgets/confirm_dialog.dart';
import '../widgets/food_image.dart';

/// Checkout satu halaman, mengikuti halaman detail restoran (desain Figma).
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

  double get _total => widget.box.hargaDiskon * _jumlah;

  double get _hemat => (widget.box.hargaNormal - widget.box.hargaDiskon) * _jumlah;

  Future<void> _submit() async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Konfirmasi reservasi',
      message: 'Pesan $_jumlah box ${widget.box.namaPaket} seharga ${rupiah(_total)}?',
      confirmLabel: 'Pesan',
    );
    if (!confirmed || !mounted || _loading) return;

    final request = context.read<CookieRequest>();
    setState(() => _loading = true);
    try {
      final response = await OrderService.createOrder(request, boxId: widget.box.id, jumlah: _jumlah);
      if (!mounted) return;
      if (response['id'] == null) {
        showSnack(context, errorMessage(response));
        return;
      }
      final order = Order.fromJson(Map<String, dynamic>.from(response as Map));
      context.read<OrderProvider>().upsert(order);
      Navigator.pushReplacementNamed(context, AppRoutes.order, arguments: order);
    } catch (_) {
      if (mounted) showSnack(context, 'Tidak dapat terhubung ke server. Coba lagi.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  static const _titleStyle = TextStyle(color: kInkDark, fontSize: 16, fontWeight: FontWeight.bold);

  String get _pickupLabel {
    final start = widget.box.pickupStart;
    final end = widget.box.pickupEnd;
    if (start == null || end == null) return 'Ambil di restoran';
    String jam(DateTime time) => DateFormat('HH:mm').format(time.toLocal());
    return 'Ambil ${jam(start)} - ${jam(end)}';
  }

  /// Foto di atas, lalu kartu restoran yang menumpuk di bawahnya.
  Widget _header() {
    return Stack(
      children: [
        Hero(
          tag: 'box-${widget.box.id}',
          child: FoodImage(
            imageUrl: widget.box.imageUrl,
            width: double.infinity,
            height: 220,
            borderRadius: BorderRadius.zero,
          ),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: IconButton.filled(
              style: IconButton.styleFrom(backgroundColor: Colors.white, foregroundColor: kInkDark),
              tooltip: MaterialLocalizations.of(context).backButtonTooltip,
              icon: const Icon(Icons.chevron_left),
              onPressed: () => Navigator.maybePop(context),
            ),
          ),
        ),
        Padding(padding: const EdgeInsets.fromLTRB(16, 180, 16, 0), child: _restaurantCard()),
      ],
    );
  }

  Widget _restaurantCard() {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(widget.box.restoran, style: const TextStyle(color: kInkDark, fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text(widget.box.alamat, style: const TextStyle(color: kMutedText, fontSize: 12)),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(color: kPickupRed, borderRadius: BorderRadius.circular(12)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_pickupLabel, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                const Text(
                  'Tunjukkan kode pickup saat mengambil pesanan',
                  style: TextStyle(color: Colors.white70, fontSize: 11),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _quantityButton(IconData icon, String tooltip, VoidCallback? onPressed) {
    return IconButton(
      icon: Icon(icon, size: 16),
      color: kPrimaryGreen,
      tooltip: tooltip,
      visualDensity: VisualDensity.compact,
      onPressed: onPressed,
    );
  }

  Widget _quantityControl() {
    return Container(
      decoration: BoxDecoration(
        color: kMintSoft,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: kPrimaryGreen),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _quantityButton(Icons.remove, 'Kurangi', _jumlah > 1 ? () => setState(() => _jumlah--) : null),
          Text('$_jumlah', style: const TextStyle(color: kInkDark, fontWeight: FontWeight.bold)),
          _quantityButton(Icons.add, 'Tambah', _jumlah < _maxQty ? () => setState(() => _jumlah++) : null),
        ],
      ),
    );
  }

  Widget _packageCard() {
    final box = widget.box;
    return AppCard(
      selected: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              FoodImage(imageUrl: box.imageUrl, width: 92, height: 100),
              if (box.diskonPersen > 0)
                Positioned(
                  top: 6,
                  left: 6,
                  child: PillLabel('Hemat ${box.diskonPersen}%', color: kPrimaryGreen, textColor: Colors.white),
                ),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  box.namaPaket,
                  style: const TextStyle(color: kInkDark, fontSize: 14, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                PillLabel('Sisa ${box.stok} box', color: kBadgeYellowSoft, textColor: kBadgeYellowText),
                const SizedBox(height: 4),
                const Text(
                  'Maks. $_maxPerOrder box per pesanan',
                  style: TextStyle(color: kMutedText, fontSize: 11),
                ),
                const SizedBox(height: 8),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.end,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (box.hargaNormal > box.hargaDiskon)
                          Text(
                            rupiah(box.hargaNormal),
                            style: const TextStyle(
                              color: kMutedText,
                              fontSize: 11,
                              decoration: TextDecoration.lineThrough,
                            ),
                          ),
                        Text(
                          rupiah(box.hargaDiskon),
                          style: const TextStyle(color: kPrimaryGreen, fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    if (_maxQty > 0) _quantityControl(),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(String label, String value, {Color color = kInkDark}) {
    final style = TextStyle(color: color, fontSize: 13);
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        children: [
          Expanded(child: Text(label, style: style)),
          const SizedBox(width: 8),
          Text(value, style: style.copyWith(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _summaryCard() {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [
              Text('Ringkasan pembayaran', style: _titleStyle),
              PillLabel('Bayar tunai di kasir'),
            ],
          ),
          const SizedBox(height: 4),
          _row('Subtotal (${_jumlah}x ${widget.box.namaPaket})', rupiah(_total)),
          if (_hemat > 0) _row('Total hemat', rupiah(_hemat), color: kPrimaryGreen),
        ],
      ),
    );
  }

  /// Bar di bagian bawah: total yang harus dibayar dan tombol pesan.
  Widget _bottomBar() {
    final soldOut = _maxQty < 1;
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: kBorderSoft)),
      ),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Total tunai (Hemat ${rupiah(_hemat)})',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: kMutedText, fontSize: 11),
                  ),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    transitionBuilder: (child, animation) => FadeTransition(
                      opacity: animation,
                      child: SlideTransition(
                        position: Tween(begin: const Offset(0, 0.4), end: Offset.zero).animate(animation),
                        child: child,
                      ),
                    ),
                    child: Text(
                      rupiah(_total),
                      key: ValueKey(_total),
                      style: const TextStyle(color: kPrimaryGreen, fontSize: 19, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: kPrimaryGreen,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: soldOut || _loading ? null : _submit,
              child: _loading
                  ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : Text(soldOut ? 'Stok habis' : 'Konfirmasi reservasi'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kSurfaceSoft,
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              _header(),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text('Paket pilihanmu', style: _titleStyle),
                    const SizedBox(height: 12),
                    _packageCard(),
                    const SizedBox(height: 16),
                    _summaryCard(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: _bottomBar(),
    );
  }
}
