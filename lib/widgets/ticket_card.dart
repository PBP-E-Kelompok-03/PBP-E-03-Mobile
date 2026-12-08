import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../config.dart';
import '../models/order.dart';

/// Tiket reservasi sesuai desain Figma: batas pengambilan, kode, ringkasan, restoran.
class TicketCard extends StatelessWidget {
  const TicketCard({super.key, required this.order, required this.showCode});

  final Order order;

  /// Hanya pemilik pesanan yang boleh melihat kode.
  final bool showCode;

  bool get _active => order.status == 'pending' || order.status == 'confirmed';

  String get _remaining {
    final left = order.kedaluwarsaPada.difference(DateTime.now());
    if (left.isNegative) return 'Waktu habis';
    return 'Sisa ${left.inHours}j ${left.inMinutes % 60}m';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: kBorderSoft),
      ),
      child: Column(
        children: [
          _header(),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                _codeArea(context),
                const SizedBox(height: 12),
                _summary(),
                const SizedBox(height: 12),
                _store(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _header() {
    return Container(
      color: kHeaderDarkGreen,
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'BATAS PENGAMBILAN',
                  style: TextStyle(color: Color(0xFF94A3B8), fontSize: 10, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(
                  'Sebelum ${DateFormat('dd/MM HH:mm').format(order.kedaluwarsaPada)}',
                  style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
          if (_active)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(color: kPickupRed, borderRadius: BorderRadius.circular(20)),
              child: Text(
                _remaining,
                style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
              ),
            ),
        ],
      ),
    );
  }

  Widget _codeArea(BuildContext context) {
    final String? info = !showCode
        ? 'Kode hanya ditampilkan kepada pemilik pesanan.'
        : (order.status == 'cancelled' || order.status == 'expired')
            ? 'Kode sudah tidak berlaku.'
            : null;
    return InkWell(
      onTap: info != null
          ? null
          : () async {
              await Clipboard.setData(ClipboardData(text: order.kodePickup));
              if (context.mounted) showSnack(context, 'Kode pickup disalin.', type: SnackType.success);
            },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        decoration: BoxDecoration(color: kSurfaceSoft, borderRadius: BorderRadius.circular(14)),
        child: Column(
          children: [
            const Text(
              'KODE RESERVASI',
              style: TextStyle(color: kMutedText, fontSize: 10, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            if (info != null)
              Text(info, textAlign: TextAlign.center, style: const TextStyle(color: kMutedText))
            else ...[
              Text(
                order.kodePickup,
                style: const TextStyle(
                  color: kPrimaryGreen,
                  fontSize: 30,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 4,
                ),
              ),
              const Text('Ketuk untuk menyalin', style: TextStyle(color: kMutedText, fontSize: 11)),
            ],
          ],
        ),
      ),
    );
  }

  Widget _summary() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: kMintSoft, borderRadius: BorderRadius.circular(12)),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '${order.jumlah}x ${order.namaPaket}',
              style: const TextStyle(color: kInkDark, fontSize: 13, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const Text(
                'TOTAL TUNAI',
                style: TextStyle(color: kMutedText, fontSize: 9, fontWeight: FontWeight.bold),
              ),
              Text(
                rupiah(order.total),
                style: const TextStyle(color: kPrimaryGreen, fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _store() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: kSurfaceSoft, borderRadius: BorderRadius.circular(12)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(order.restoran, style: const TextStyle(color: kInkDark, fontWeight: FontWeight.bold)),
          Text(order.alamat, style: const TextStyle(color: kMutedText, fontSize: 11)),
        ],
      ),
    );
  }
}
