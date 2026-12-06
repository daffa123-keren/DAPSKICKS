import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/theme.dart';
import '../models/models.dart';
import '../services/api_client.dart';
import '../services/app_state.dart';
import '../widgets/store_widgets.dart';
import 'order_pages.dart';

class AdminOrdersPage extends StatefulWidget {
  const AdminOrdersPage({super.key});

  @override
  State<AdminOrdersPage> createState() => _AdminOrdersPageState();
}

class _AdminOrdersPageState extends State<AdminOrdersPage> {
  List<OrderModel> _orders = [];
  String? _filter;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final result = await context.read<AppState>().api.orders(
        limit: 100,
        status: _filter,
      );
      if (mounted) setState(() => _orders = result.items);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Daftar pesanan gagal dimuat.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Order management'),
        actions: [
          IconButton(onPressed: _load, icon: const Icon(Icons.refresh_rounded)),
        ],
      ),
      body: Column(
        children: [
          SizedBox(
            height: 45,
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 17),
              scrollDirection: Axis.horizontal,
              children: [
                _OrderFilter(
                  label: 'Semua',
                  selected: _filter == null,
                  onTap: () => _select(null),
                ),
                for (final status in const [
                  'pending',
                  'processing',
                  'shipped',
                  'completed',
                  'cancelled',
                ])
                  _OrderFilter(
                    label: _statusLabel(status),
                    selected: _filter == status,
                    onTap: () => _select(status),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Expanded(
            child: _loading && _orders.isEmpty
                ? const LoadingView(label: 'Memuat pesanan...')
                : _error != null && _orders.isEmpty
                ? ErrorView(message: _error!, onRetry: _load)
                : _orders.isEmpty
                ? RefreshIndicator(
                    onRefresh: _load,
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: const [
                        SizedBox(
                          height: 300,
                          child: EmptyState(
                            title: 'Belum ada pesanan',
                            message: 'Pesanan customer akan muncul di sini.',
                            icon: Icons.receipt_long_outlined,
                          ),
                        ),
                      ],
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: _load,
                    child: ListView.separated(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(17, 6, 17, 22),
                      itemCount: _orders.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final order = _orders[index];
                        return Material(
                          color: AppColors.white,
                          borderRadius: BorderRadius.circular(19),
                          child: InkWell(
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => OrderDetailPage(
                                  orderId: order.id,
                                  isAdmin: true,
                                ),
                              ),
                            ),
                            borderRadius: BorderRadius.circular(19),
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Row(
                                children: [
                                  CircleAvatar(
                                    backgroundColor: const Color(0xFFEDEAFF),
                                    child: Text(
                                      order.customerName?.isNotEmpty == true
                                          ? order.customerName![0].toUpperCase()
                                          : '#',
                                      style: const TextStyle(
                                        color: AppColors.accent,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 11),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          order.customerName ??
                                              'Customer #${order.userId}',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          'Order #${order.id} · ${order.items.length} item',
                                          style: const TextStyle(
                                            color: AppColors.secondaryText,
                                            fontSize: 11,
                                          ),
                                        ),
                                        const SizedBox(height: 5),
                                        Text(
                                          formatPrice(order.totalPrice),
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  StatusChip(status: order.status),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  void _select(String? status) {
    setState(() => _filter = status);
    _load();
  }
}

class _OrderFilter extends StatelessWidget {
  const _OrderFilter({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 7),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
        selectedColor: AppColors.primary,
        showCheckmark: false,
        side: BorderSide(
          color: selected ? AppColors.primary : AppColors.border,
        ),
        labelStyle: TextStyle(
          color: selected ? AppColors.white : AppColors.text,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

String _statusLabel(String status) => switch (status) {
  'pending' => 'Menunggu',
  'processing' => 'Diproses',
  'shipped' => 'Dikirim',
  'completed' => 'Selesai',
  'cancelled' => 'Dibatalkan',
  _ => status,
};
