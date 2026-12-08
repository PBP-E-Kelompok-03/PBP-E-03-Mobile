import 'dart:convert';

import 'package:pbp_django_auth/pbp_django_auth.dart';

import '../config.dart';

/// Semua panggilan API akun. Halaman tidak menulis URL sendiri.
class AuthService {
  static Future<dynamic> login(CookieRequest request, String username, String password) {
    return request.login('$baseUrl/api/auth/login/', {
      'username': username,
      'password': password,
    });
  }

  static Future<dynamic> loginGoogle(CookieRequest request, String idToken) {
    return request.login('$baseUrl/api/auth/google/', {'id_token': idToken});
  }

  static Future<dynamic> register(
    CookieRequest request, {
    required String username,
    required String password1,
    required String password2,
    required String role,
  }) {
    return request.postJson(
      '$baseUrl/api/auth/register/',
      jsonEncode({
        'username': username,
        'password1': password1,
        'password2': password2,
        'role': role,
      }),
    );
  }

  static Future<dynamic> me(CookieRequest request) {
    return request.get('$baseUrl/api/auth/me/');
  }

  static Future<dynamic> logout(CookieRequest request) {
    return request.logout('$baseUrl/api/auth/logout/');
  }
}
