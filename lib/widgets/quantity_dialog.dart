import 'package:flutter/material.dart';

import '../config.dart';

/// Dialog untuk mengubah jumlah box. Mengembalikan jumlah baru, atau null kalau batal.
Future<int?> showQuantityDialog(BuildContext context, {required int initial, int max = 3}) {
  var jumlah = initial;
  return showDialog<int>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        title: const Text('Ubah jumlah'),
        content: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton.outlined(
              tooltip: 'Kurangi',
              icon: const Icon(Icons.remove),
              onPressed: jumlah > 1 ? () => setState(() => jumlah--) : null,
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                transitionBuilder: (child, animation) => ScaleTransition(scale: animation, child: child),
                child: Text(
                  '$jumlah',
                  key: ValueKey(jumlah),
                  style: const TextStyle(color: kInkDark, fontSize: 24, fontWeight: FontWeight.bold),
                ),
              ),
            ),
            IconButton.filled(
              tooltip: 'Tambah',
              icon: const Icon(Icons.add),
              onPressed: jumlah < max ? () => setState(() => jumlah++) : null,
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Batal')),
          FilledButton(
            onPressed: jumlah == initial ? null : () => Navigator.pop(dialogContext, jumlah),
            child: const Text('Simpan'),
          ),
        ],
      ),
    ),
  );
}
