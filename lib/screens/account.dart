import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../config.dart';
import '../services/auth_service.dart';
import '../widgets/confirm_dialog.dart';
import '../widgets/offline_view.dart';

/// Halaman akun: data pengguna dari /api/auth/me/ dan tombol keluar.
class AccountPage extends StatefulWidget {
  const AccountPage({super.key, required this.onLogout});

  final VoidCallback onLogout;

  @override
  State<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends State<AccountPage> {
  late Future<Map<String, dynamic>> _user;

  @override
  void initState() {
    super.initState();
    _user = _fetchUser();
  }

  Future<Map<String, dynamic>> _fetchUser() async {
    final request = context.read<CookieRequest>();
    final response = await AuthService.me(request);
    if (response is Map && response['username'] != null) {
      return Map<String, dynamic>.from(response);
    }
    throw Exception(errorMessage(response));
  }

  Future<void> _confirmLogout() async {
    final ok = await showConfirmDialog(
      context,
      title: 'Keluar akun?',
      message: 'Kamu perlu masuk lagi untuk memesan.',
      confirmLabel: 'Keluar',
    );
    if (ok) widget.onLogout();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>>(
      future: _user,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return OfflineView(
            onRetry: () => setState(() {
              _user = _fetchUser();
            }),
          );
        }
        final user = snapshot.data!;
        final username = user['username'].toString();
        final role = user['role'] == 'buyer' ? 'Pembeli' : 'Mitra Restoran';
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const CircleAvatar(
              radius: 40,
              backgroundColor: kPrimaryGreen,
              child: Icon(Icons.person, size: 44, color: Colors.white),
            ),
            const SizedBox(height: 12),
            Text(
              username,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 20),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.badge_outlined),
                    title: const Text('Username'),
                    subtitle: Text(username),
                  ),
                  ListTile(
                    leading: const Icon(Icons.verified_user_outlined),
                    title: const Text('Peran'),
                    subtitle: Text(role),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _confirmLogout,
              icon: const Icon(Icons.logout),
              label: const Text('Keluar'),
            ),
          ],
        );
      },
    );
  }
}
