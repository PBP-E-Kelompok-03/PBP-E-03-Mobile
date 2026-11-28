import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../providers/order_provider.dart';
import '../widgets/order_card.dart';
import 'box_list.dart';
import 'order_detail.dart';

class OrderListPage extends StatefulWidget {
  const OrderListPage({super.key});

  @override
  State<OrderListPage> createState() => _OrderListPageState();
}

class _OrderListPageState extends State<OrderListPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _load();
    });
  }

  Future<void> _load() {
    return context.read<OrderProvider>().fetch(context.read<CookieRequest>());
  }

  Widget _message(String text) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        Padding(padding: const EdgeInsets.all(32), child: Center(child: Text(text, textAlign: TextAlign.center))),
      ],
    );
  }

  Widget _body(OrderProvider provider) {
    final orders = provider.orders;
    final stillLoading = provider.loading || (!provider.hasFetched && provider.error == null);
    if (orders.isEmpty) {
      if (stillLoading) return const Center(child: CircularProgressIndicator());
      if (provider.error != null) {
        return _message('${provider.error}\nTarik ke bawah untuk mencoba lagi.');
      }
      return _message('Belum ada pesanan.');
    }
    final hasError = provider.error != null;
    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      itemCount: orders.length + (hasError ? 1 : 0),
      itemBuilder: (context, i) {
        if (hasError && i == 0) {
          return Padding(
            padding: const EdgeInsets.all(12),
            child: Text(
              '${provider.error} Menampilkan data terakhir.',
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          );
        }
        final order = orders[i - (hasError ? 1 : 0)];
        return OrderCard(
          order: order,
          onTap: () async {
            await Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => OrderDetailPage(order: order)),
            );
            if (mounted) _load();
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<OrderProvider>();
    final isBuyer = context.watch<CookieRequest>().jsonData['role'] == 'buyer';
    return Scaffold(
      body: RefreshIndicator(onRefresh: _load, child: _body(provider)),
      floatingActionButton: isBuyer
          ? FloatingActionButton.extended(
              onPressed: () async {
                await Navigator.push(context, MaterialPageRoute(builder: (_) => const BoxListPage()));
                if (mounted) _load();
              },
              icon: const Icon(Icons.add),
              label: const Text('Pesan'),
            )
          : null,
    );
  }
}
