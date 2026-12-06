import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/theme.dart';
import '../models/models.dart';
import '../services/api_client.dart';
import '../services/app_state.dart';
import '../widgets/store_widgets.dart';
import 'order_pages.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  List<ProductModel> _products = [];
  List<CategoryModel> _categories = [];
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
      final result = await Future.wait<Object>([
        api.products(limit: 8),
        api.categories(),
      ]);
      if (!mounted) return;
      _products = (result[0] as PageResult<ProductModel>).items;
      _categories = result[1] as List<CategoryModel>;
    } on ApiException catch (error) {
      if (mounted) _error = error.message;
    } catch (_) {
      if (mounted) _error = 'Data beranda tidak dapat dimuat.';
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _openCatalog({String search = '', int? categoryId}) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            CatalogPage(initialSearch: search, initialCategoryId: categoryId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AppState>().user;
    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _load,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 26),
            children: [
              Row(
                children: [
                  const Expanded(child: DapkicksLogo()),
                  IconButton.filledTonal(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const OrderHistoryPage(),
                      ),
                    ),
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.white,
                      foregroundColor: AppColors.primary,
                    ),
                    icon: const Icon(Icons.receipt_long_outlined),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              Text(
                'Hi, ${user?.name.split(' ').first ?? 'sneakerhead'} 👋',
                style: const TextStyle(
                  color: AppColors.secondaryText,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Find your\nnext step.',
                style: Theme.of(context).textTheme.headlineLarge,
              ),
              const SizedBox(height: 18),
              InkWell(
                onTap: () => _openCatalog(),
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 15,
                    vertical: 13,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Row(
                    children: [
                      Icon(
                        Icons.search_rounded,
                        color: AppColors.secondaryText,
                      ),
                      SizedBox(width: 10),
                      Text(
                        'Cari sneakers, brand, atau kategori',
                        style: TextStyle(color: AppColors.secondaryText),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              _PromoBanner(onTap: () => _openCatalog()),
              const SizedBox(height: 23),
              SectionHeading(
                title: 'Kategori',
                actionLabel: 'Lihat semua',
                onAction: () => _openCatalog(),
              ),
              const SizedBox(height: 8),
              if (_loading && _categories.isEmpty)
                const SizedBox(
                  height: 45,
                  child: Center(
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                )
              else if (_categories.isEmpty)
                const Text(
                  'Kategori akan tampil setelah tersedia di toko.',
                  style: TextStyle(color: AppColors.secondaryText),
                )
              else
                SizedBox(
                  height: 44,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _categories.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 9),
                    itemBuilder: (context, index) {
                      final category = _categories[index];
                      return ActionChip(
                        onPressed: () => _openCatalog(categoryId: category.id),
                        avatar: const Icon(
                          Icons.sports,
                          size: 17,
                          color: AppColors.accent,
                        ),
                        label: Text(category.name),
                        backgroundColor: AppColors.white,
                        side: const BorderSide(color: AppColors.border),
                      );
                    },
                  ),
                ),
              const SizedBox(height: 20),
              SectionHeading(
                title: 'Just dropped',
                actionLabel: 'Explore',
                onAction: () => _openCatalog(),
              ),
              const SizedBox(height: 8),
              if (_loading && _products.isEmpty)
                const SizedBox(
                  height: 205,
                  child: LoadingView(label: 'Memuat koleksi terbaru...'),
                )
              else if (_error != null && _products.isEmpty)
                ErrorView(message: _error!, onRetry: _load)
              else if (_products.isEmpty)
                const EmptyState(
                  title: 'Koleksi sedang disiapkan',
                  message:
                      'Produk akan tampil di sini setelah admin menambahkannya.',
                )
              else
                SizedBox(
                  height: 245,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _products.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 12),
                    itemBuilder: (context, index) {
                      final product = _products[index];
                      return SizedBox(
                        width: 168,
                        child: ProductCard(
                          product: product,
                          imageBackground: _productBackground(index),
                          onTap: () => _openProduct(product),
                          onAdd: () => _addToCart(context, product),
                        ),
                      );
                    },
                  ),
                ),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: const Color(0xFFEDEAFF),
                  borderRadius: BorderRadius.circular(21),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.local_shipping_outlined,
                      color: AppColors.accent,
                      size: 27,
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Sneaker hunting, made easy',
                            style: TextStyle(fontWeight: FontWeight.w800),
                          ),
                          SizedBox(height: 3),
                          Text(
                            'Lihat katalog dan stok terbaru langsung dari toko.',
                            style: TextStyle(
                              color: AppColors.secondaryText,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => _openCatalog(),
                      icon: const Icon(Icons.arrow_forward_rounded),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openProduct(ProductModel product) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ProductDetailPage(productId: product.id),
      ),
    );
  }

  void _addToCart(BuildContext context, ProductModel product) {
    try {
      context.read<AppState>().addToCart(product);
      showMessage(context, '${product.name} ditambahkan ke keranjang.');
    } on StateError catch (error) {
      showMessage(context, error.message, isError: true);
    }
  }
}

class _PromoBanner extends StatelessWidget {
  const _PromoBanner({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: Container(
        height: 158,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(24),
          gradient: const LinearGradient(
            colors: [Color(0xFF17171A), Color(0xFF34303F)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Stack(
          children: [
            const Positioned(
              right: -9,
              top: 3,
              bottom: 0,
              width: 205,
              child: Opacity(
                opacity: 0.94,
                child: SneakerPlaceholder(color: AppColors.white),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 19, 12, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    'THE NEXT\nPAIR IS YOURS',
                    style: TextStyle(
                      color: AppColors.white,
                      fontSize: 21,
                      height: 1.15,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Explore the latest sneakers',
                    style: TextStyle(color: Colors.white70, fontSize: 11),
                  ),
                  const SizedBox(height: 10),
                  FilledButton(
                    onPressed: onTap,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.white,
                      foregroundColor: AppColors.primary,
                      minimumSize: const Size(102, 34),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                    ),
                    child: const Text(
                      'Shop now',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Color _productBackground(int index) {
  const backgrounds = [
    Color(0xFFE5E1F7),
    Color(0xFFF2E8D8),
    Color(0xFFDCEDEA),
    Color(0xFFF2E0E2),
  ];
  return backgrounds[index % backgrounds.length];
}

class CatalogPage extends StatefulWidget {
  const CatalogPage({
    super.key,
    this.initialSearch = '',
    this.initialCategoryId,
  });

  final String initialSearch;
  final int? initialCategoryId;

  @override
  State<CatalogPage> createState() => _CatalogPageState();
}

class _CatalogPageState extends State<CatalogPage> {
  final _search = TextEditingController();
  final _scroll = ScrollController();
  Timer? _debounce;
  List<ProductModel> _products = [];
  List<CategoryModel> _categories = [];
  int? _categoryId;
  int _page = 1;
  int _total = 0;
  bool _loading = true;
  bool _loadingMore = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _search.text = widget.initialSearch;
    _categoryId = widget.initialCategoryId;
    _scroll.addListener(_onScroll);
    _loadCategories();
    _load(reset: true);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    _scroll
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  Future<void> _loadCategories() async {
    try {
      final categories = await context.read<AppState>().api.categories();
      if (mounted) setState(() => _categories = categories);
    } on ApiException catch (error) {
      if (mounted) showMessage(context, error.message, isError: true);
    }
  }

  Future<void> _load({bool reset = false}) async {
    if (reset) {
      setState(() {
        _loading = true;
        _loadingMore = false;
        _error = null;
        _page = 1;
        _products = [];
      });
    } else {
      setState(() => _loadingMore = true);
    }
    try {
      final requestedPage = reset ? 1 : _page + 1;
      final result = await context.read<AppState>().api.products(
        page: requestedPage,
        limit: 20,
        search: _search.text,
        categoryId: _categoryId,
      );
      if (!mounted) return;
      setState(() {
        _products = reset ? result.items : [..._products, ...result.items];
        _total = result.total;
        _page = requestedPage;
        _error = null;
      });
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Katalog gagal dimuat.');
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
          _loadingMore = false;
        });
      }
    }
  }

  void _onScroll() {
    if (!_scroll.hasClients || _loading || _loadingMore) return;
    if (_scroll.position.extentAfter < 350 && _products.length < _total) {
      _load();
    }
  }

  void _searchChanged(String _) {
    _debounce?.cancel();
    _debounce = Timer(
      const Duration(milliseconds: 350),
      () => _load(reset: true),
    );
  }

  void _selectCategory(int? id) {
    setState(() => _categoryId = id);
    _load(reset: true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Explore sneakers'),
        actions: [
          IconButton(
            onPressed: () => _load(reset: true),
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Muat ulang',
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 10),
              child: TextField(
                controller: _search,
                onChanged: _searchChanged,
                decoration: InputDecoration(
                  hintText: 'Cari nama atau deskripsi produk',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _search.text.isEmpty
                      ? null
                      : IconButton(
                          onPressed: () {
                            _search.clear();
                            _load(reset: true);
                          },
                          icon: const Icon(Icons.close_rounded),
                        ),
                ),
              ),
            ),
            SizedBox(
              height: 43,
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                scrollDirection: Axis.horizontal,
                children: [
                  _CategoryFilterChip(
                    label: 'Semua',
                    selected: _categoryId == null,
                    onTap: () => _selectCategory(null),
                  ),
                  for (final category in _categories)
                    _CategoryFilterChip(
                      label: category.name,
                      selected: category.id == _categoryId,
                      onTap: () => _selectCategory(category.id),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: _loading && _products.isEmpty
                  ? const LoadingView(label: 'Memuat katalog...')
                  : _error != null && _products.isEmpty
                  ? ErrorView(
                      message: _error!,
                      onRetry: () => _load(reset: true),
                    )
                  : _products.isEmpty
                  ? RefreshIndicator(
                      onRefresh: () => _load(reset: true),
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        children: const [
                          SizedBox(
                            height: 300,
                            child: EmptyState(
                              title: 'Belum ada sneakers',
                              message: 'Coba kata kunci atau kategori lain.',
                              icon: Icons.search_off_rounded,
                            ),
                          ),
                        ],
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: () => _load(reset: true),
                      child: GridView.builder(
                        controller: _scroll,
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 5, 16, 20),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              crossAxisSpacing: 12,
                              mainAxisSpacing: 12,
                              childAspectRatio: 0.72,
                            ),
                        itemCount: _products.length + (_loadingMore ? 2 : 0),
                        itemBuilder: (context, index) {
                          if (index >= _products.length) {
                            return const Center(
                              child: CircularProgressIndicator(strokeWidth: 2),
                            );
                          }
                          final product = _products[index];
                          return ProductCard(
                            product: product,
                            imageBackground: _productBackground(index),
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) =>
                                    ProductDetailPage(productId: product.id),
                              ),
                            ),
                            onAdd: () {
                              try {
                                context.read<AppState>().addToCart(product);
                                showMessage(
                                  context,
                                  'Ditambahkan ke keranjang.',
                                );
                              } on StateError catch (error) {
                                showMessage(
                                  context,
                                  error.message,
                                  isError: true,
                                );
                              }
                            },
                          );
                        },
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryFilterChip extends StatelessWidget {
  const _CategoryFilterChip({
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
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
        selectedColor: AppColors.primary,
        backgroundColor: AppColors.white,
        side: BorderSide(
          color: selected ? AppColors.primary : AppColors.border,
        ),
        labelStyle: TextStyle(
          color: selected ? AppColors.white : AppColors.text,
          fontWeight: FontWeight.w700,
          fontSize: 12,
        ),
        showCheckmark: false,
      ),
    );
  }
}

class ProductDetailPage extends StatefulWidget {
  const ProductDetailPage({super.key, required this.productId});

  final int productId;

  @override
  State<ProductDetailPage> createState() => _ProductDetailPageState();
}

class _ProductDetailPageState extends State<ProductDetailPage> {
  Future<ProductModel>? _future;
  int _quantity = 1;

  @override
  void initState() {
    super.initState();
    _future = context.read<AppState>().api.product(widget.productId);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Details'),
        actions: [
          IconButton(
            onPressed: () => Navigator.of(
              context,
            ).push(MaterialPageRoute<void>(builder: (_) => const CartPage())),
            icon: const Icon(Icons.shopping_bag_outlined),
          ),
        ],
      ),
      body: FutureBuilder<ProductModel>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const LoadingView(label: 'Memuat detail produk...');
          }
          if (snapshot.hasError) {
            final error = snapshot.error;
            return ErrorView(
              message: error is ApiException
                  ? error.message
                  : 'Detail produk gagal dimuat.',
              onRetry: () => setState(
                () => _future = context.read<AppState>().api.product(
                  widget.productId,
                ),
              ),
            );
          }
          final product = snapshot.data!;
          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(18, 8, 18, 22),
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(26),
                      child: SizedBox(
                        height: 305,
                        child: ProductImage(
                          url: product.imageUrl,
                          productName: product.name,
                          background: const Color(0xFFEDEAF7),
                          padding: 18,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                product.categoryName ?? 'Sneakers',
                                style: const TextStyle(
                                  color: AppColors.accent,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                product.name,
                                style: Theme.of(
                                  context,
                                ).textTheme.headlineMedium,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          formatPrice(product.price),
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Icon(
                          product.stock > 0
                              ? Icons.check_circle_outline_rounded
                              : Icons.remove_circle_outline_rounded,
                          size: 17,
                          color: product.stock > 0
                              ? AppColors.success
                              : AppColors.danger,
                        ),
                        const SizedBox(width: 7),
                        Text(
                          product.stock > 0
                              ? 'Stok tersedia · ${product.stock} pasang'
                              : 'Stok sedang habis',
                          style: const TextStyle(
                            color: AppColors.secondaryText,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 19),
                    const SectionHeading(title: 'About this pair'),
                    Text(
                      product.description?.trim().isNotEmpty == true
                          ? product.description!
                          : 'Informasi tambahan untuk produk ini belum tersedia.',
                      style: const TextStyle(
                        color: AppColors.secondaryText,
                        height: 1.55,
                      ),
                    ),
                  ],
                ),
              ),
              SafeArea(
                top: false,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(18, 12, 18, 14),
                  decoration: const BoxDecoration(
                    color: AppColors.white,
                    border: Border(top: BorderSide(color: AppColors.border)),
                  ),
                  child: Row(
                    children: [
                      _QuantityControl(
                        value: _quantity,
                        max: product.stock,
                        onChanged: (value) => setState(() => _quantity = value),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: SizedBox(
                          height: 50,
                          child: FilledButton(
                            onPressed: product.stock == 0
                                ? null
                                : () => _addProduct(product),
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: AppColors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            child: const Text('Add to cart'),
                          ),
                        ),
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

  void _addProduct(ProductModel product) {
    try {
      context.read<AppState>().addToCart(product, quantity: _quantity);
      showMessage(context, 'Produk ditambahkan ke keranjang.');
    } on StateError catch (error) {
      showMessage(context, error.message, isError: true);
    }
  }
}

class CartPage extends StatelessWidget {
  const CartPage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final lines = state.cart.values.toList(growable: false);
    return Scaffold(
      appBar: AppBar(title: Text('My cart (${state.cartCount})')),
      body: lines.isEmpty
          ? EmptyState(
              title: 'Keranjang masih kosong',
              message: 'Jelajahi katalog dan tambahkan sneakers pilihanmu.',
              icon: Icons.shopping_bag_outlined,
              actionLabel: 'Explore sneakers',
              onAction: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const CatalogPage()),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
              itemCount: lines.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final line = lines[index];
                return _CartProductCard(line: line);
              },
            ),
      bottomNavigationBar: lines.isEmpty
          ? null
          : SafeArea(
              top: false,
              child: Container(
                padding: const EdgeInsets.fromLTRB(20, 15, 20, 14),
                decoration: const BoxDecoration(
                  color: AppColors.white,
                  border: Border(top: BorderSide(color: AppColors.border)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Subtotal',
                            style: TextStyle(color: AppColors.secondaryText),
                          ),
                        ),
                        Text(
                          formatPrice(state.cartTotal),
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 17,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Total akan dihitung ulang oleh backend saat checkout.',
                        style: TextStyle(
                          color: AppColors.secondaryText,
                          fontSize: 11,
                        ),
                      ),
                    ),
                    const SizedBox(height: 13),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: FilledButton(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const CheckoutPage(),
                          ),
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: AppColors.white,
                        ),
                        child: const Text('Checkout'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

class _CartProductCard extends StatelessWidget {
  const _CartProductCard({required this.line});

  final CartLine line;

  @override
  Widget build(BuildContext context) {
    final product = line.product;
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: SizedBox(
              width: 82,
              height: 82,
              child: ProductImage(
                url: product.imageUrl,
                productName: product.name,
                padding: 5,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                Text(
                  product.categoryName ?? 'Sneakers',
                  style: const TextStyle(
                    color: AppColors.secondaryText,
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  formatPrice(product.price),
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
              ],
            ),
          ),
          const SizedBox(width: 7),
          Column(
            children: [
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: () =>
                    context.read<AppState>().removeFromCart(product.id),
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  color: AppColors.danger,
                  size: 20,
                ),
              ),
              _QuantityControl(
                value: line.quantity,
                max: product.stock,
                compact: true,
                onChanged: (quantity) {
                  try {
                    context.read<AppState>().setCartQuantity(
                      product.id,
                      quantity,
                    );
                  } on StateError catch (error) {
                    showMessage(context, error.message, isError: true);
                  }
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _QuantityControl extends StatelessWidget {
  const _QuantityControl({
    required this.value,
    required this.max,
    required this.onChanged,
    this.compact = false,
  });

  final int value;
  final int max;
  final ValueChanged<int> onChanged;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final buttonSize = compact ? 25.0 : 32.0;
    return Container(
      padding: EdgeInsets.all(compact ? 3 : 5),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _QuantityButton(
            icon: Icons.remove_rounded,
            size: buttonSize,
            onTap: value > 1 ? () => onChanged(value - 1) : null,
          ),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: compact ? 7 : 10),
            child: Text(
              '$value',
              style: TextStyle(
                fontSize: compact ? 12 : 14,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          _QuantityButton(
            icon: Icons.add_rounded,
            size: buttonSize,
            onTap: value < max ? () => onChanged(value + 1) : null,
          ),
        ],
      ),
    );
  }
}

class _QuantityButton extends StatelessWidget {
  const _QuantityButton({
    required this.icon,
    required this.size,
    required this.onTap,
  });

  final IconData icon;
  final double size;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(50),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: onTap == null ? AppColors.border : AppColors.white,
          shape: BoxShape.circle,
        ),
        child: Icon(icon, size: size * 0.62, color: AppColors.primary),
      ),
    );
  }
}

class CheckoutPage extends StatefulWidget {
  const CheckoutPage({super.key});

  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  bool _busy = false;

  Future<void> _placeOrder() async {
    setState(() => _busy = true);
    try {
      final order = await context.read<AppState>().checkout();
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => OrderDetailPage(orderId: order.id),
        ),
      );
    } on ApiException catch (error) {
      if (mounted) showMessage(context, error.message, isError: true);
    } catch (_) {
      if (mounted) {
        showMessage(
          context,
          'Pesanan gagal dibuat. Coba beberapa saat lagi.',
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final lines = state.cart.values.toList(growable: false);
    return Scaffold(
      appBar: AppBar(title: const Text('Checkout')),
      body: lines.isEmpty
          ? const EmptyState(
              title: 'Keranjang kosong',
              message: 'Tambahkan produk sebelum melakukan checkout.',
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 24),
              children: [
                Container(
                  padding: const EdgeInsets.all(17),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(21),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SectionHeading(title: 'Order summary'),
                      for (final line in lines)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 9),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '${line.product.name}  ×  ${line.quantity}',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Text(formatPrice(line.total)),
                            ],
                          ),
                        ),
                      const Divider(height: 24),
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Total sementara',
                              style: TextStyle(fontWeight: FontWeight.w800),
                            ),
                          ),
                          Text(
                            formatPrice(state.cartTotal),
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEDEAFF),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.info_outline_rounded, color: AppColors.accent),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Pesanan akan dicatat sebagai pending. Pembayaran tidak diproses di aplikasi ini.',
                          style: TextStyle(height: 1.45, fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
      bottomNavigationBar: lines.isEmpty
          ? null
          : SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: SizedBox(
                  height: 53,
                  child: FilledButton(
                    onPressed: _busy ? null : _placeOrder,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.white,
                    ),
                    child: _busy
                        ? const SizedBox(
                            height: 21,
                            width: 21,
                            child: CircularProgressIndicator(
                              color: AppColors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : const Text('Konfirmasi pesanan'),
                  ),
                ),
              ),
            ),
    );
  }
}
