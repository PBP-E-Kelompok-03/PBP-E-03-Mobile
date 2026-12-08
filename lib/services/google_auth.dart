import 'package:google_sign_in/google_sign_in.dart';

import '../config.dart';

/// Mengambil ID token dari akun Google yang dipilih pengguna (Android).
class GoogleAuth {
  static Future<void>? _initialized;

  static Future<String?> idToken() async {
    _initialized ??= GoogleSignIn.instance.initialize(serverClientId: googleClientId);
    await _initialized;
    final account = await GoogleSignIn.instance.authenticate();
    return account.authentication.idToken;
  }
}
