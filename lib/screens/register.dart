import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../config.dart';
import '../services/auth_service.dart';
import '../widgets/auth_layout.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key, this.mitra = false});

  /// true kalau dibuka dari tab Mitra di halaman masuk.
  final bool mitra;

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _username = TextEditingController();
  final _password1 = TextEditingController();
  final _password2 = TextEditingController();
  late bool _mitra = widget.mitra;
  bool _loading = false;

  @override
  void dispose() {
    _username.dispose();
    _password1.dispose();
    _password2.dispose();
    super.dispose();
  }

  Future<void> _register(CookieRequest request) async {
    if (_loading || !_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      final response = await AuthService.register(
        request,
        username: _username.text.trim(),
        password1: _password1.text,
        password2: _password2.text,
        role: _mitra ? 'partner' : 'buyer',
      );
      if (!mounted) return;
      if (response['status'] == true) {
        showSnack(context, 'Akun berhasil dibuat. Silakan masuk.', type: SnackType.success);
        Navigator.pop(context);
      } else {
        showSnack(context, errorMessage(response));
      }
    } catch (_) {
      if (mounted) showSnack(context, 'Tidak dapat terhubung ke server. Coba lagi.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Widget _field(
    String label,
    String hint,
    TextEditingController controller, {
    required FormFieldValidator<String> validator,
    bool obscure = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 12),
        Text(label, style: authStyle(12, bold: true)),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          obscureText: obscure,
          decoration: authDecoration(hint),
          validator: validator,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final request = context.watch<CookieRequest>();
    return AuthLayout(
      mitra: _mitra,
      actionLabel: 'Masuk',
      onAction: () => Navigator.pop(context),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            RoleTabs(mitra: _mitra, onChanged: (value) => setState(() => _mitra = value)),
            const SizedBox(height: 18),
            Text(_mitra ? 'Daftar jadi mitra' : 'Buat akun baru', style: authStyle(20, bold: true)),
            Text(
              _mitra
                  ? 'Jual stok surplus restoranmu.'
                  : 'Daftar untuk menyelamatkan makanan di sekitarmu.',
              style: authStyle(12, color: kMutedText),
            ),
            const SizedBox(height: 4),
            _field(
              'Username',
              'Nama pengguna',
              _username,
              validator: (value) => value == null || value.trim().isEmpty ? 'Username tidak boleh kosong!' : null,
            ),
            _field(
              'Kata sandi',
              'Minimal 8 karakter',
              _password1,
              obscure: true,
              validator: (value) => value == null || value.isEmpty ? 'Password tidak boleh kosong!' : null,
            ),
            _field(
              'Konfirmasi kata sandi',
              'Ulangi kata sandi',
              _password2,
              obscure: true,
              validator: (value) => value != _password1.text ? 'Konfirmasi password tidak sama!' : null,
            ),
            const SizedBox(height: 20),
            FilledButton(
              style: authButtonStyle(),
              onPressed: _loading ? null : () => _register(request),
              child: _loading
                  ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Daftar'),
            ),
            const SizedBox(height: 12),
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text('Sudah punya akun?', style: authStyle(12, color: kMutedText)),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text('Masuk di sini', style: authStyle(12, color: kPrimaryGreen, bold: true)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
