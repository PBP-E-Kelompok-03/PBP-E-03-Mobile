import 'package:flutter/material.dart';

import '../models/box.dart';
import '../models/order.dart';
import '../screens/box_list.dart';
import '../screens/checkout.dart';
import '../screens/home.dart';
import '../screens/login.dart';
import '../screens/order_detail.dart';
import '../screens/register.dart';
import '../screens/review_page.dart';
import '../widgets/auth_gate.dart';

/// Semua rute aplikasi di satu tempat. Halaman dibuka dengan nama rute:
/// Navigator.pushNamed(context, AppRoutes.checkout, arguments: box);
class AppRoutes {
  const AppRoutes._();

  // '/' dipakai untuk login karena Flutter selalu membuka rute '/' lebih dulu.
  static const String login = '/';
  static const String register = '/register';
  static const String home = '/home';
  static const String boxes = '/boxes';
  static const String checkout = '/checkout'; // arguments: Box
  static const String order = '/order'; // arguments: Order
  static const String review = '/review'; // arguments: Order, hasil: bool

  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    final args = settings.arguments;
    switch (settings.name) {
      case login:
        return _route(settings, const LoginPage());
      case register:
        return _route(settings, RegisterPage(mitra: args == true));
      case home:
        return _route(settings, const AuthGate(child: HomePage()));
      case boxes:
        return _route(settings, const BoxListPage());
      case checkout:
        if (args is Box) return _route(settings, CheckoutPage(box: args));
        return _notFound(settings);
      case order:
        if (args is Order) return _route(settings, OrderDetailPage(order: args));
        return _notFound(settings);
      case review:
        // Tipe <bool> supaya hasil Navigator.pop(context, true) bisa diterima.
        if (args is Order) return _route<bool>(settings, ReviewPage(order: args));
        return _notFound(settings);
      default:
        return _notFound(settings);
    }
  }

  static MaterialPageRoute<T> _route<T>(RouteSettings settings, Widget page) {
    return MaterialPageRoute<T>(settings: settings, builder: (_) => page);
  }

  // Rute tidak dikenal atau argumen salah: tampilkan halaman pesan, bukan crash.
  static Route<dynamic> _notFound(RouteSettings settings) {
    return _route(
      settings,
      Scaffold(
        appBar: AppBar(title: const Text('Halaman tidak ditemukan')),
        body: Center(child: Text('Rute "${settings.name}" tidak tersedia.')),
      ),
    );
  }
}
