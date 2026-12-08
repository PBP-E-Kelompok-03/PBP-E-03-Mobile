import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../config.dart';
import '../services/auth_service.dart';
import '../core/app_routes.dart';
import '../features/location_map/location_map_page.dart';
import '../providers/order_provider.dart';
import 'account.dart';
import 'food_home_page.dart';
import 'order_list.dart';
import 'review_list_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _index = 2;

  static const _titles = ['Food', 'Peta Restoran', 'Pesanan', 'Ulasan', 'Akun'];

  Future<void> _logout(CookieRequest request) async {
    await AuthService.logout(request);
    if (!mounted) return;
    context.read<OrderProvider>().clear();
    Navigator.pushReplacementNamed(context, AppRoutes.login);
  }

  @override
  Widget build(BuildContext context) {
    final request = context.watch<CookieRequest>();
    final pages = [
      FoodHomePage(
        onOpenMap: () => setState(() => _index = 1),
        onOpenOrders: () => setState(() => _index = 2),
        onLogout: () => _logout(request),
      ),
      const LocationMapPage(),
      const OrderListPage(),
      ReviewListPage(
        onViewOrders: () {
          setState(() => _index = 2);
        },
      ),
      AccountPage(onLogout: () => _logout(request)),
    ];
    return Scaffold(
      appBar: _index == 0
          ? null
          : AppBar(
              title: Text(_titles[_index]),
              backgroundColor: _index == 1 ? kDarkGreen : null,
              scrolledUnderElevation: _index == 1 ? 0 : null,
              actions: [
                IconButton(
                    icon: const Icon(Icons.logout),
                    onPressed: () => _logout(request))
              ],
            ),
      body: pages[_index],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.restaurant), label: 'Food'),
          NavigationDestination(icon: Icon(Icons.map), label: 'Peta'),
          NavigationDestination(
              icon: Icon(Icons.shopping_bag), label: 'Pesanan'),
          NavigationDestination(icon: Icon(Icons.star), label: 'Ulasan'),
          NavigationDestination(icon: Icon(Icons.person), label: 'Akun'),
        ],
      ),
    );
  }
}
