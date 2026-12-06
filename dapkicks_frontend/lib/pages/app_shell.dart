import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/theme.dart';
import '../services/app_state.dart';
import 'admin_pages.dart';
import 'customer_pages.dart';
import 'order_pages.dart';
import 'profile_page.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AppState>().user;
    if (user == null) return const SizedBox.shrink();

    final isAdmin = user.isAdmin;
    final pages = isAdmin
        ? const <Widget>[
            AdminDashboardPage(),
            AdminProductsPage(),
            AdminCategoriesPage(),
            AdminOrdersPage(),
            ProfilePage(),
          ]
        : const <Widget>[
            HomePage(),
            CatalogPage(),
            CartPage(),
            OrderHistoryPage(),
            ProfilePage(),
          ];
    final labels = isAdmin
        ? const ['Home', 'Produk', 'Kategori', 'Pesanan', 'Akun']
        : const ['Home', 'Shop', 'Cart', 'Pesanan', 'Akun'];
    final icons = isAdmin
        ? const [
            Icons.space_dashboard_outlined,
            Icons.inventory_2_outlined,
            Icons.category_outlined,
            Icons.receipt_long_outlined,
            Icons.person_outline_rounded,
          ]
        : const [
            Icons.home_outlined,
            Icons.search_rounded,
            Icons.shopping_bag_outlined,
            Icons.receipt_long_outlined,
            Icons.person_outline_rounded,
          ];

    return Scaffold(
      backgroundColor: AppColors.background,
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: _StoreNavigationBar(
        index: _index,
        labels: labels,
        icons: icons,
        onSelected: (index) => setState(() => _index = index),
      ),
    );
  }
}

class _StoreNavigationBar extends StatelessWidget {
  const _StoreNavigationBar({
    required this.index,
    required this.labels,
    required this.icons,
    required this.onSelected,
  });

  final int index;
  final List<String> labels;
  final List<IconData> icons;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final cartCount = context.select<AppState, int>((state) => state.cartCount);
    return SafeArea(
      top: false,
      child: Container(
        margin: const EdgeInsets.fromLTRB(14, 4, 14, 10),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 22,
              offset: const Offset(0, 7),
            ),
          ],
        ),
        child: Row(
          children: List.generate(labels.length, (itemIndex) {
            final selected = itemIndex == index;
            final isCart = labels[itemIndex] == 'Cart';
            return Expanded(
              child: InkWell(
                onTap: () => onSelected(itemIndex),
                borderRadius: BorderRadius.circular(20),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOut,
                  padding: EdgeInsets.symmetric(
                    horizontal: selected ? 11 : 4,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: selected ? AppColors.primary : Colors.transparent,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Icon(
                            icons[itemIndex],
                            size: 20,
                            color: selected
                                ? AppColors.white
                                : AppColors.secondaryText,
                          ),
                          if (isCart && cartCount > 0)
                            Positioned(
                              right: -7,
                              top: -6,
                              child: Container(
                                width: 15,
                                height: 15,
                                alignment: Alignment.center,
                                decoration: const BoxDecoration(
                                  color: AppColors.accent,
                                  shape: BoxShape.circle,
                                ),
                                child: Text(
                                  '$cartCount',
                                  style: const TextStyle(
                                    color: AppColors.white,
                                    fontSize: 8,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      if (selected) ...[
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            labels[itemIndex],
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}
