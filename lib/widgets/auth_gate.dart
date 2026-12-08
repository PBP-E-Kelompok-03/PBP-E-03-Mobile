import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../providers/order_provider.dart';
import '../screens/login.dart';
import '../services/auth_service.dart';

/// Memastikan data akun (termasuk peran) ada sebelum membuka [child].
/// Perlu karena data login hanya disimpan di memori: setelah halaman web
/// di-refresh, cookie sesi masih ada tetapi perannya kosong.
class AuthGate extends StatefulWidget {
  const AuthGate({super.key, required this.child});

  final Widget child;

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  late final Future<bool> _ready;

  @override
  void initState() {
    super.initState();
    _ready = _restore();
  }

  Future<bool> _restore() async {
    final request = context.read<CookieRequest>();
    if (request.jsonData['role'] != null) return true;
    final orders = context.read<OrderProvider>();
    try {
      final user = await AuthService.me(request);
      if (user is! Map || user['role'] == null) return false;
      request.jsonData = Map<String, dynamic>.from(user);
      request.loggedIn = true;
      await orders.startSession(user['username'].toString());
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _ready,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        return snapshot.data == true ? widget.child : const LoginPage();
      },
    );
  }
}
