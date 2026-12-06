import 'package:flutter/material.dart';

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

void showSnack(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}
