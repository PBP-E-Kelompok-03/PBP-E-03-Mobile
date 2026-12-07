import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../config.dart';

/// Voucher berisi kode pickup. Ketuk untuk menyalin kode.
class VoucherCard extends StatelessWidget {
  final String code;
  final String restoran;

  const VoucherCard({super.key, required this.code, required this.restoran});

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () async {
          await Clipboard.setData(ClipboardData(text: code));
          if (context.mounted) showSnack(context, 'Kode pickup disalin.', type: SnackType.success);
        },
        child: Column(
          children: [
            Container(
              width: double.infinity,
              color: kGreen,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: const Row(
                children: [
                  Icon(Icons.confirmation_number, color: Colors.white),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Voucher Pickup',
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Text(restoran, textAlign: TextAlign.center),
                  const SizedBox(height: 8),
                  Text(
                    code,
                    style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 4,
                      color: kDarkGreen,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Ketuk untuk menyalin',
                    style: TextStyle(fontSize: 12, color: Colors.black54),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
