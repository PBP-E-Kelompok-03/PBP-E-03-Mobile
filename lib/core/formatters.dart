import 'package:intl/intl.dart';

/// Format rupiah memakai package intl, contoh: Rp 25.000
final NumberFormat _rupiah = NumberFormat.currency(
  locale: 'id_ID',
  symbol: 'Rp ',
  decimalDigits: 0,
);

String rupiah(num value) => _rupiah.format(value);

/// Nama lama yang masih dipakai modul Food. Hasilnya sama dengan [rupiah].
String rupiahFormatted(num value) => rupiah(value);
