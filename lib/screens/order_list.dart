import 'dart:async';

import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../config.dart';
import '../core/app_routes.dart';
import '../models/order.dart';
import '../providers/order_provider.dart';
import '../widgets/confirm_dialog.dart';
import '../widgets/offline_view.dart';
import '../widgets/order_card.dart';
import 'order_detail.dart';

class OrderListPage extends StatefulWidget {
  const OrderListPage({super.key, this.onBrowseFood});

  /// Membuka tab Food untuk memilih restoran dan memesan.
  final VoidCallback? onBrowseFood;

  @override
  State<OrderListPage> createState() => _OrderListPageState();
}

class _OrderListPageState extends State<OrderListPage> {
  static const _statuses = ['pending', 'confirmed', 'completed', 'cancelled', 'expired'];

  final _search = TextEditingController();
  Timer? _debounce;
  String _query = '';
  String? _statusFilter;
  int? _selectedId;

  /// Mulai lebar ini, daftar dan detail tampil berdampingan (tablet/landscape).
  static const _wideBreakpoint = 840.0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _load();
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() {
    return context.read<OrderProvider>().fetch(context.read<CookieRequest>());
  }

  /// Pencarian baru dijalankan 350 ms setelah pengguna berhenti mengetik,
  /// supaya daftar tidak difilter ulang di setiap huruf.
  void _onSearchChanged(String value) {
    setState(() {});
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (mounted) setState(() => _query = value.trim().toLowerCase());
    });
  }

  void _clearSearch() {
    _debounce?.cancel();
    _search.clear();
    setState(() => _query = '');
  }

  List<Order> _filtered(List<Order> orders) {
    return orders.where((order) {
      if (_statusFilter != null && order.status != _statusFilter) return false;
      if (_query.isEmpty) return true;
      return order.namaPaket.toLowerCase().contains(_query) ||
          order.restoran.toLowerCase().contains(_query);
    }).toList();
  }

  Future<bool> _swipeToCancel(Order order) async {
    final ok = await showConfirmDialog(
      context,
      title: 'Batalkan pesanan?',
      message: '${order.namaPaket} akan dibatalkan.',
      confirmLabel: 'Batalkan',
    );
    if (!ok || !mounted) return false;
    final result = await context
        .read<OrderProvider>()
        .perform(context.read<CookieRequest>(), order, 'cancel');
    if (mounted) {
      showSnack(context, result.message,
          type: result.success ? SnackType.success : SnackType.error);
    }
    // Kartu tidak dihapus oleh Dismissible: provider yang mengubah statusnya,
    // jadi kartu otomatis kehilangan geser-untuk-batal saat status berubah.
    return false;
  }

  Future<bool> _swipeToDelete(Order order) async {
    final ok = await showConfirmDialog(
      context,
      title: 'Hapus riwayat?',
      message: '${order.namaPaket} akan dihapus permanen.',
      confirmLabel: 'Hapus',
    );
    if (!ok || !mounted) return false;
    final result = await context.read<OrderProvider>().delete(context.read<CookieRequest>(), order);
    if (mounted) {
      showSnack(context, result.message,
          type: result.success ? SnackType.success : SnackType.error);
    }
    // Sama seperti batal: provider yang menghapus kartunya dari daftar.
    return false;
  }

  Widget _message(String text) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        Padding(
          padding: const EdgeInsets.all(32),
          child: Center(child: Text(text, textAlign: TextAlign.center)),
        ),
      ],
    );
  }

  Widget _filters() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
          child: TextField(
            controller: _search,
            onChanged: _onSearchChanged,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Cari paket atau restoran',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _search.text.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.clear),
                      tooltip: 'Hapus pencarian',
                      onPressed: _clearSearch,
                    ),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(24)),
              contentPadding: const EdgeInsets.symmetric(vertical: 0),
            ),
          ),
        ),
        SizedBox(
          height: 48,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: const Text('Semua'),
                  selected: _statusFilter == null,
                  onSelected: (_) => setState(() => _statusFilter = null),
                ),
              ),
              for (final status in _statuses)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(statusLabel(status)),
                    selected: _statusFilter == status,
                    onSelected: (_) => setState(() => _statusFilter = status),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _body(OrderProvider provider, bool isBuyer, bool wide) {
    final all = provider.orders;
    final stillLoading = provider.loading || (!provider.hasFetched && provider.error == null);
    if (all.isEmpty) {
      if (stillLoading) return const Center(child: CircularProgressIndicator());
      if (provider.error != null) {
        return OfflineView(message: provider.error!, onRetry: _load);
      }
      return _message('Belum ada pesanan.');
    }
    final orders = _filtered(all);
    if (orders.isEmpty) return _message('Tidak ada pesanan yang cocok.');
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
        final card = OrderCard(
          order: order,
          selected: wide && order.id == _selectedId,
          onTap: () async {
            if (wide) {
              setState(() => _selectedId = order.id);
              return;
            }
            await Navigator.pushNamed(context, AppRoutes.order, arguments: order);
            if (mounted) _load();
          },
        );
        // Geser hanya untuk pesanan sendiri (kode pickup hanya ada pada pemiliknya).
        final canCancel = order.status == 'pending';
        final canDelete = order.status == 'cancelled' || order.status == 'expired';
        if (!isBuyer || order.kodePickup.isEmpty || !(canCancel || canDelete)) return card;
        return Dismissible(
          key: ValueKey('order-${order.id}'),
          direction: DismissDirection.endToStart,
          confirmDismiss: (_) => canCancel ? _swipeToCancel(order) : _swipeToDelete(order),
          background: Container(
            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.red.shade400,
              borderRadius: BorderRadius.circular(12),
            ),
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.only(right: 24),
            child: Icon(canCancel ? Icons.cancel : Icons.delete, color: Colors.white),
          ),
          child: card,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<OrderProvider>();
    final isBuyer = context.watch<CookieRequest>().jsonData['role'] == 'buyer';
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= _wideBreakpoint;
          final list = Column(
            children: [
              _filters(),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: _load,
                  child: _body(provider, isBuyer, wide),
                ),
              ),
            ],
          );
          if (!wide) return list;
          final selected = _selectedId == null ? null : provider.byId(_selectedId!);
          return Row(
            children: [
              SizedBox(width: 400, child: list),
              const VerticalDivider(width: 1),
              Expanded(
                child: selected == null
                    ? const Center(child: Text('Pilih pesanan untuk melihat detail.'))
                    : OrderDetailPage(
                        key: ValueKey('detail-${selected.id}'),
                        order: selected,
                        embedded: true,
                      ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: isBuyer
          ? FloatingActionButton.extended(
              onPressed: widget.onBrowseFood ??
                  () async {
                    await Navigator.pushNamed(context, AppRoutes.boxes);
                    if (mounted) _load();
                  },
              icon: const Icon(Icons.add),
              label: const Text('Pesan'),
            )
          : null,
    );
  }
}
