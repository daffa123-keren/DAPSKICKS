import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/theme.dart';
import '../models/models.dart';
import '../services/api_client.dart';
import '../services/app_state.dart';
import '../widgets/store_widgets.dart';
import 'admin_order_page.dart';
import 'order_pages.dart';

class AdminDashboardPage extends StatefulWidget {
  const AdminDashboardPage({super.key});

  @override
  State<AdminDashboardPage> createState() => _AdminDashboardPageState();
}

class _AdminDashboardPageState extends State<AdminDashboardPage> {
  int _productCount = 0;
  int _categoryCount = 0;
  int _orderCount = 0;
  int _pendingCount = 0;
  List<OrderModel> _recentOrders = [];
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
      final api = context.read<AppState>().api;
      final results = await Future.wait<Object>([
        api.products(limit: 1),
        api.categories(),
        api.orders(limit: 5),
        api.orders(limit: 1, status: 'pending'),
      ]);
      if (!mounted) return;
      final products = results[0] as PageResult<ProductModel>;
      final categories = results[1] as List<CategoryModel>;
      final orders = results[2] as PageResult<OrderModel>;
      final pendingOrders = results[3] as PageResult<OrderModel>;
      setState(() {
        _productCount = products.total;
        _categoryCount = categories.length;
        _orderCount = orders.total;
        _pendingCount = pendingOrders.total;
        _recentOrders = orders.items;
      });
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Dashboard gagal dimuat.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final name =
        context.watch<AppState>().user?.name.split(' ').first ?? 'Admin';
    return Scaffold(
      appBar: AppBar(
        title: const DapkicksLogo(),
        actions: [
          IconButton(
            onPressed: _load,
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Muat ulang dashboard',
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(19, 8, 19, 26),
          children: [
            Text(
              'Good day, $name',
              style: const TextStyle(
                color: AppColors.secondaryText,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Store overview',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 18),
            if (_error != null)
              ErrorView(message: _error!, onRetry: _load)
            else if (_loading)
              const SizedBox(height: 140, child: LoadingView())
            else
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 11,
                mainAxisSpacing: 11,
                childAspectRatio: 1.65,
                children: [
                  _StatCard(
                    label: 'Produk',
                    value: '$_productCount',
                    icon: Icons.inventory_2_outlined,
                    color: const Color(0xFFEDEAFF),
                  ),
                  _StatCard(
                    label: 'Kategori',
                    value: '$_categoryCount',
                    icon: Icons.category_outlined,
                    color: const Color(0xFFE6F2EE),
                  ),
                  _StatCard(
                    label: 'Pesanan',
                    value: '$_orderCount',
                    icon: Icons.receipt_long_outlined,
                    color: const Color(0xFFFFEFDF),
                  ),
                  _StatCard(
                    label: 'Menunggu',
                    value: '$_pendingCount',
                    icon: Icons.hourglass_bottom_rounded,
                    color: const Color(0xFFE8EFF9),
                  ),
                ],
              ),
            const SizedBox(height: 22),
            SectionHeading(
              title: 'Pesanan terbaru',
              actionLabel: 'Lihat semua',
              onAction: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const AdminOrdersPage(),
                ),
              ),
            ),
            if (_loading && _recentOrders.isEmpty)
              const SizedBox(
                height: 100,
                child: LoadingView(label: 'Memuat pesanan...'),
              )
            else if (_recentOrders.isEmpty)
              const EmptyState(
                title: 'Belum ada pesanan',
                message: 'Pesanan baru akan muncul di bagian ini.',
                icon: Icons.receipt_long_outlined,
              )
            else
              for (final order in _recentOrders)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _RecentOrderTile(
                    order: order,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            OrderDetailPage(orderId: order.id, isAdmin: true),
                      ),
                    ),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icon, size: 18, color: AppColors.primary),
              ),
              const Spacer(),
              const Icon(
                Icons.north_east_rounded,
                size: 15,
                color: AppColors.secondaryText,
              ),
            ],
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                value,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(width: 7),
              Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Text(
                  label,
                  style: const TextStyle(
                    color: AppColors.secondaryText,
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RecentOrderTile extends StatelessWidget {
  const _RecentOrderTile({required this.order, required this.onTap});

  final OrderModel order;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(13),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: const Color(0xFFEDEAFF),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.receipt_long_outlined,
                  color: AppColors.accent,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      order.customerName ?? 'Order #${order.id}',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '#${order.id} · ${formatDate(order.createdAt)}',
                      style: const TextStyle(
                        color: AppColors.secondaryText,
                        fontSize: 11,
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
  }
}
