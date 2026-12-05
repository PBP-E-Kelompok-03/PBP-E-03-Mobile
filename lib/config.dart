// Konfigurasi aplikasi. Warna, tema, dan helper bersama
export 'core/app_theme.dart';
export 'core/formatters.dart';
export 'core/order_status.dart';
export 'core/ui_helpers.dart';

const String baseUrl = String.fromEnvironment(
  'BASE_URL',
  defaultValue: 'https://dyah-zhafira-dibuang-sayang.pws.cs.ui.ac.id',
);
