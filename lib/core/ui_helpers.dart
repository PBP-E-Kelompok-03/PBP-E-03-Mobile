import 'package:flutter/material.dart';

/// Jenis pesan menentukan warna snackbar: hijau, merah, atau oranye.
enum SnackType { success, error, warning }

/// Mengambil pesan yang ramah dibaca dari respons error Django/DRF.
String errorMessage(dynamic response) {
  if (response is Map) {
    for (final key in ['error', 'message', 'detail']) {
      if (response[key] != null) return response[key].toString();
    }
    if (response.isNotEmpty) {
      final first = response.values.first;
      return (first is List ? first.first : first).toString();
    }
  }
  return 'Terjadi kesalahan.';
}

void showSnack(BuildContext context, String message, {SnackType type = SnackType.error}) {
  final (Color color, IconData icon) = switch (type) {
    SnackType.success => (const Color(0xFF15803D), Icons.check_circle),
    SnackType.error => (const Color(0xFFDC2626), Icons.error),
    SnackType.warning => (const Color(0xFFB45309), Icons.warning),
  };
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        backgroundColor: color,
        content: Row(
          children: [
            Icon(icon, color: Colors.white),
            const SizedBox(width: 12),
            Expanded(child: Text(message, style: const TextStyle(color: Colors.white))),
          ],
        ),
      ),
    );
}
