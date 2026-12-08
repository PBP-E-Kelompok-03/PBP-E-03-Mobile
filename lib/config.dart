// Konfigurasi aplikasi. Warna, tema, dan helper bersama
export 'core/app_theme.dart';
export 'core/formatters.dart';
export 'core/order_status.dart';
export 'core/ui_helpers.dart';

const String baseUrl = String.fromEnvironment(
  'BASE_URL',
  defaultValue: 'https://dyah-zhafira-dibuang-sayang.pws.cs.ui.ac.id',
);

/// Client ID bertipe "Web application", sama dengan GOOGLE_CLIENT_ID di Django.
/// Nilai ini bukan rahasia. Kalau kosong, tombol Google dinonaktifkan.
const String googleClientId = String.fromEnvironment('GOOGLE_CLIENT_ID', defaultValue: '658815461023-mg0ld6kr9u96814ef5c6refoa82rtlfe.apps.googleusercontent.com');
