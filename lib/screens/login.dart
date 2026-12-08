import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config.dart';
import '../services/auth_service.dart';
import '../services/google_auth.dart';
import '../core/app_routes.dart';
import '../providers/order_provider.dart';
import '../widgets/auth_layout.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _username = TextEditingController();
  final _password = TextEditingController();

  bool _loading = false;
  bool _mitra = false;
  bool _remember = false;

  static const _rememberKey = 'remember_me';

  @override
  void initState() {
    super.initState();
    _restoreSession();
  }

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  /// "Ingat saya": kalau sesinya masih berlaku, langsung masuk ke beranda.
  Future<void> _restoreSession() async {
    final request = context.read<CookieRequest>();
    final orders = context.read<OrderProvider>();
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!(prefs.getBool(_rememberKey) ?? false)) return;
      final me = await AuthService.me(request);
      if (me['role'] == null || !mounted) return;
      request.jsonData = Map<String, dynamic>.from(me as Map);
      request.loggedIn = true;
      await orders.startSession('${me['username']}');
      if (mounted) Navigator.pushReplacementNamed(context, AppRoutes.home);
    } catch (_) {
      // Sesi tidak bisa dipulihkan: tetap di halaman masuk.
    }
  }

  Future<void> _login(CookieRequest request) async {
    if (_loading || !_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      final response = await AuthService.login(
        request,
        _username.text.trim(),
        _password.text,
      );
      if (!mounted) return;
      await _finishLogin(request, response, _username.text.trim());
    } catch (_) {
      if (mounted) {
        showSnack(context, 'Tidak dapat terhubung ke server. Coba lagi.');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _finishLogin(
    CookieRequest request,
    dynamic response,
    String username,
  ) async {
    if (!request.loggedIn) {
      showSnack(context, errorMessage(response));
      return;
    }
    final isPartner = response['role'] == 'partner';
    if (isPartner != _mitra) {
      // Tab yang dipilih harus sesuai dengan peran akun.
      await AuthService.logout(request);
      if (mounted) {
        final tab = isPartner ? 'Mitra' : 'Konsumen';
        showSnack(
          context,
          'Akun ini terdaftar sebagai $tab. Pilih tab $tab.',
          type: SnackType.warning,
        );
      }
      return;
    }
    final orders = context.read<OrderProvider>();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_rememberKey, _remember);
    await orders.startSession(username);
    if (mounted) Navigator.pushReplacementNamed(context, AppRoutes.home);
  }

  Future<void> _loginGoogle() async {
    if (_loading) return;
    if (kIsWeb || googleClientId.isEmpty) {
      showSnack(
        context,
        'Login Google hanya tersedia di aplikasi Android.',
        type: SnackType.warning,
      );
      return;
    }
    final request = context.read<CookieRequest>();
    setState(() => _loading = true);
    try {
      final token = await GoogleAuth.idToken();
      if (token == null || !mounted) return;
      final response = await AuthService.loginGoogle(request, token);
      if (!mounted) return;
      await _finishLogin(request, response, '${response['username']}');
    } on GoogleSignInException catch (e) {
      if (mounted && e.code != GoogleSignInExceptionCode.canceled) {
        showSnack(context, 'Login dengan Google gagal (${e.code.name}).');
      }
    } catch (_) {
      if (mounted) {
        showSnack(context, 'Tidak dapat terhubung ke server. Coba lagi.');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Widget _googleButton() {
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(44),
        backgroundColor: kSurfaceSoft,
        side: const BorderSide(color: kBorderSoft),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      onPressed: _loginGoogle,
      child: Text('Google', style: authStyle(13, bold: true)),
    );
  }

  Widget _label(String text) => Text(text, style: authStyle(12, bold: true));

  Widget _form(CookieRequest request) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RoleTabs(
            mitra: _mitra,
            onChanged: (value) => setState(() => _mitra = value),
          ),
          const SizedBox(height: 18),
          Text(
            _mitra ? 'Portal mitra' : 'Selamat datang kembali',
            style: authStyle(20, bold: true),
          ),
          Text(
            _mitra
                ? 'Kelola stok surplus dan validasi voucher.'
                : 'Masuk untuk lihat makanan surplus di sekitarmu.',
            style: authStyle(12, color: kMutedText),
          ),
          if (!_mitra) ...[
            const SizedBox(height: 16),
            _googleButton(),
            const SizedBox(height: 14),
            Row(
              children: [
                const Expanded(child: Divider(color: kBorderSoft)),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Text(
                    'atau dengan username',
                    style: authStyle(11, color: kMutedText),
                  ),
                ),
                const Expanded(child: Divider(color: kBorderSoft)),
              ],
            ),
          ],
          const SizedBox(height: 12),
          _label('Username'),
          const SizedBox(height: 6),
          TextFormField(
            controller: _username,
            decoration: authDecoration('Nama pengguna'),
            validator: (value) => value == null || value.trim().isEmpty
                ? 'Username tidak boleh kosong!'
                : null,
          ),
          const SizedBox(height: 12),
          _label('Kata sandi'),
          const SizedBox(height: 6),
          TextFormField(
            controller: _password,
            obscureText: true,
            decoration: authDecoration('Minimal 8 karakter'),
            validator: (value) => value == null || value.isEmpty
                ? 'Password tidak boleh kosong!'
                : null,
          ),
          Row(
            children: [
              Checkbox(
                value: _remember,
                onChanged: (value) =>
                    setState(() => _remember = value ?? false),
              ),
              Text('Ingat saya', style: authStyle(12, color: kMutedText)),
            ],
          ),
          const SizedBox(height: 6),
          FilledButton(
            style: authButtonStyle(),
            onPressed: _loading ? null : () => _login(request),
            child: _loading
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Masuk'),
          ),
          const SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                _mitra ? 'Belum jadi mitra?' : 'Belum punya akun?',
                style: authStyle(12, color: kMutedText),
              ),
              TextButton(
                onPressed: () => Navigator.pushNamed(
                  context,
                  AppRoutes.register,
                  arguments: _mitra,
                ),
                child: Text(
                  _mitra ? 'Daftar jadi mitra' : 'Daftar gratis',
                  style: authStyle(12, color: kPrimaryGreen, bold: true),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final request = context.watch<CookieRequest>();
    return AuthLayout(mitra: _mitra, child: _form(request));
  }
}
