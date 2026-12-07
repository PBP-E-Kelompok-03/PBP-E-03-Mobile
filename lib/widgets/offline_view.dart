import 'package:flutter/material.dart';

/// Tampilan saat data gagal dimuat, misalnya karena tidak ada internet.
class OfflineView extends StatelessWidget {
  const OfflineView({
    super.key,
    required this.onRetry,
    this.message = 'Tidak dapat terhubung ke server.\nPeriksa koneksi internet kamu.',
  });

  final VoidCallback onRetry;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.wifi_off, size: 56, color: Colors.grey),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Coba lagi'),
            ),
          ],
        ),
      ),
    );
  }
}
