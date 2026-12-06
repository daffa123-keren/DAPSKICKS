import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/theme.dart';
import '../models/models.dart';
import '../services/api_client.dart';
import '../services/app_state.dart';
import '../widgets/store_widgets.dart';

class OrderHistoryPage extends StatefulWidget {
  const OrderHistoryPage({super.key});

  @override
  State<OrderHistoryPage> createState() => _OrderHistoryPageState();
}

class _OrderHistoryPageState extends State<OrderHistoryPage> {
  List<OrderModel> _orders = [];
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
      final result = await context.read<AppState>().api.orders(limit: 100);
      if (mounted) setState(() => _orders = result.items);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Riwayat pesanan gagal dimuat.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My orders'),
        actions: [
          IconButton(
            onPressed: _load,
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Muat ulang',
          ),
        ],
      ),
      body: _loading && _orders.isEmpty
          ? const LoadingView(label: 'Memuat pesanan...')
          : _error != null && _orders.isEmpty
          ? ErrorView(message: _error!, onRetry: _load)
          : _orders.isEmpty
          ? const EmptyState(
              title: 'Belum ada pesanan',
              message: 'Pesanan yang kamu buat akan muncul di sini.',
              icon: Icons.receipt_long_outlined,
            )
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView.separated(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(17, 8, 17, 24),
                itemCount: _orders.length,
                separatorBuilder: (_, _) => const SizedBox(height: 11),
                itemBuilder: (context, index) {
                  final order = _orders[index];
                  return _OrderCard(
                    order: order,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => OrderDetailPage(orderId: order.id),
                      ),
                    ),
                  );
                },
              ),
            ),
    );
  }
}

class OrderDetailPage extends StatefulWidget {
  const OrderDetailPage({
    super.key,
    required this.orderId,
    this.isAdmin = false,
  });

  final int orderId;
  final bool isAdmin;

  @override
  State<OrderDetailPage> createState() => _OrderDetailPageState();
}

class _OrderDetailPageState extends State<OrderDetailPage> {
  Future<OrderModel>? _future;
  bool _updating = false;

  @override
  void initState() {
    super.initState();
    _future = context.read<AppState>().api.order(widget.orderId);
  }

  Future<void> _changeStatus(String status) async {
    setState(() => _updating = true);
    try {
      await context.read<AppState>().api.updateOrderStatus(
        widget.orderId,
        status,
      );
      if (!mounted) return;
      showMessage(context, 'Status pesanan diperbarui.');
      setState(
        () => _future = context.read<AppState>().api.order(widget.orderId),
      );
    } on ApiException catch (error) {
      if (mounted) showMessage(context, error.message, isError: true);
    } finally {
      if (mounted) setState(() => _updating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Order #${widget.orderId}')),
      body: FutureBuilder<OrderModel>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const LoadingView(label: 'Memuat detail pesanan...');
          }
          if (snapshot.hasError) {
            final error = snapshot.error;
            return ErrorView(
              message: error is ApiException
                  ? error.message
                  : 'Detail pesanan gagal dimuat.',
              onRetry: () => setState(
                () => _future = context.read<AppState>().api.order(
                  widget.orderId,
                ),
              ),
            );
          }
          final order = snapshot.data!;
          final transitions = widget.isAdmin
              ? _allowedNextStatuses(order.status)
              : const <String>[];
          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
                  children: [
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        borderRadius: BorderRadius.circular(21),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '#${order.id}',
                                  style: Theme.of(context).textTheme.titleLarge,
                                ),
                              ),
                              StatusChip(status: order.status),
                            ],
                          ),
                          const SizedBox(height: 9),
                          Text(
                            formatDate(order.createdAt),
                            style: const TextStyle(
                              color: AppColors.secondaryText,
                            ),
                          ),
                          if (widget.isAdmin && order.customerName != null) ...[
                            const Divider(height: 25),
                            const Text(
                              'Customer',
                              style: TextStyle(
                                color: AppColors.secondaryText,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              order.customerName!,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    const SectionHeading(title: 'Items'),
                    for (final item in order.items)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _OrderItemTile(item: item),
                      ),
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Total',
                              style: TextStyle(fontWeight: FontWeight.w800),
                            ),
                          ),
                          Text(
                            formatPrice(order.totalPrice),
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (transitions.isNotEmpty)
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(18, 8, 18, 15),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Update status',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 9),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: transitions
                              .map(
                                (status) => OutlinedButton(
                                  onPressed: _updating
                                      ? null
                                      : () => _changeStatus(status),
                                  child: Text(_statusLabel(status)),
                                ),
                              )
                              .toList(),
                        ),
                        if (_updating)
                          const Padding(
                            padding: EdgeInsets.only(top: 10),
                            child: LinearProgressIndicator(),
                          ),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.order, required this.onTap});

  final OrderModel order;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '#${order.id}',
                      style: const TextStyle(fontWeight: FontWeight.w900),
                    ),
                  ),
                  StatusChip(status: order.status),
                ],
              ),
              const SizedBox(height: 7),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${order.items.length} item · ${formatDate(order.createdAt)}',
                      style: const TextStyle(
                        color: AppColors.secondaryText,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  Text(
                    formatPrice(order.totalPrice),
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ],
              ),
              if (order.items.isNotEmpty) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    for (final item in order.items.take(3))
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(9),
                          child: SizedBox(
                            width: 42,
                            height: 42,
                            child: ProductImage(
                              url: item.imageUrl,
                              productName: item.productName,
                              padding: 3,
                            ),
                          ),
                        ),
                      ),
                    const Spacer(),
                    const Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 15,
                      color: AppColors.secondaryText,
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _OrderItemTile extends StatelessWidget {
  const _OrderItemTile({required this.item});

  final OrderItemModel item;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(17),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              width: 66,
              height: 66,
              child: ProductImage(
                url: item.imageUrl,
                productName: item.productName,
                padding: 4,
              ),
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.productName ?? 'Sneaker',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                Text(
                  '${item.quantity} × ${formatPrice(item.price)}',
                  style: const TextStyle(
                    color: AppColors.secondaryText,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          Text(
            formatPrice(item.quantity * item.price),
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

List<String> _allowedNextStatuses(String status) => switch (status) {
  'pending' => const ['processing', 'cancelled'],
  'processing' => const ['shipped', 'cancelled'],
  'shipped' => const ['completed'],
  _ => const [],
};

String _statusLabel(String status) => switch (status) {
  'processing' => 'Tandai diproses',
  'shipped' => 'Tandai dikirim',
  'completed' => 'Tandai selesai',
  'cancelled' => 'Batalkan pesanan',
  _ => status,
};
