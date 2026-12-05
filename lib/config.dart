// Konfigurasi aplikasi. Warna, tema, dan helper bersama 
export 'core/app_theme.dart';
export 'core/formatters.dart';
export 'core/order_status.dart';
export 'core/ui_helpers.dart';

const String baseUrl = 'http://10.0.2.2:8000';

const Color kGreen = Color(0xFF38761D);
const Color kDarkGreen = Color(0xFF18310C);
const Color kOrange = Color(0xFFF19C34);
const Color kBackground = Color(0xFFF6F6F2);

const Color kHeaderDarkGreen = Color(0xFF072D1D);
const Color kPrimaryGreen = Color(0xFF006C41);
const Color kAccentMint = Color(0xFF40E576);
const Color kMintSoft = Color(0xFFE8F7F0);
const Color kInkDark = Color(0xFF121C2A);
const Color kMutedText = Color(0xFF3E4941);
const Color kSurfaceSoft = Color(0xFFF7F9FF);
const Color kBorderSoft = Color(0xFFE5E7EB);
const Color kBadgeOrange = Color(0xFFFF7918);
const Color kBadgeYellowSoft = Color(0xFFFEF3C7);
const Color kBadgeYellowText = Color(0xFFB45309);
const Color kPickupRed = Color(0xFFDC2626);

String rupiah(num value) => 'Rp ${value.toStringAsFixed(0)}';

String rupiahFormatted(num value) {
  final isNegative = value < 0;
  final digits = value.abs().round().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) {
      buffer.write('.');
    }
    buffer.write(digits[i]);
  }
  return '${isNegative ? '-' : ''}Rp $buffer';
}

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
const String baseUrl = 'https://dyah-zhafira-dibuang-sayang.pws.cs.ui.ac.id';
