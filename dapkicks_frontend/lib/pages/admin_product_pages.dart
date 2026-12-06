import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../config/api_config.dart';
import '../config/theme.dart';
import '../models/models.dart';
import '../services/api_client.dart';
import '../services/app_state.dart';
import '../widgets/store_widgets.dart';

class AdminProductsPage extends StatefulWidget {
  const AdminProductsPage({super.key});

  @override
  State<AdminProductsPage> createState() => _AdminProductsPageState();
}

class _AdminProductsPageState extends State<AdminProductsPage> {
  List<ProductModel> _products = [];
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
      final result = await context.read<AppState>().api.products(limit: 100);
      if (mounted) setState(() => _products = result.items);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Daftar produk gagal dimuat.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _edit([ProductModel? product]) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => ProductEditorPage(product: product),
      ),
    );
    if (saved == true) _load();
  }

  Future<void> _delete(ProductModel product) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus produk?'),
        content: Text('Produk "${product.name}" akan dihapus dari katalog.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;
    try {
      await context.read<AppState>().api.deleteProduct(product.id);
      if (mounted) {
        showMessage(context, 'Produk berhasil dihapus.');
        _load();
      }
    } on ApiException catch (error) {
      if (mounted) showMessage(context, error.message, isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Product management'),
        actions: [
          IconButton(onPressed: _load, icon: const Icon(Icons.refresh_rounded)),
        ],
      ),
      body: _loading && _products.isEmpty
          ? const LoadingView(label: 'Memuat produk...')
          : _error != null && _products.isEmpty
          ? ErrorView(message: _error!, onRetry: _load)
          : _products.isEmpty
          ? RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  SizedBox(
                    height: 390,
                    child: EmptyState(
                      title: 'Belum ada produk',
                      message: 'Tambahkan sneakers pertama ke katalog.',
                      actionLabel: 'Tambah produk',
                      onAction: _edit,
                    ),
                  ),
                ],
              ),
            )
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView.separated(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(17, 8, 17, 90),
                itemCount: _products.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final product = _products[index];
                  return _AdminProductTile(
                    product: product,
                    onEdit: () => _edit(product),
                    onDelete: () => _delete(product),
                  );
                },
              ),
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _edit(),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Tambah produk'),
      ),
    );
  }
}

class _AdminProductTile extends StatelessWidget {
  const _AdminProductTile({
    required this.product,
    required this.onEdit,
    required this.onDelete,
  });

  final ProductModel product;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(19),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: SizedBox(
              width: 75,
              height: 75,
              child: ProductImage(
                url: product.imageUrl,
                productName: product.name,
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
                  product.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                Text(
                  product.categoryName ?? 'Tanpa kategori',
                  style: const TextStyle(
                    color: AppColors.secondaryText,
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${formatPrice(product.price)} · Stok ${product.stock}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          PopupMenuButton<String>(
            onSelected: (value) => value == 'edit' ? onEdit() : onDelete(),
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'edit', child: Text('Edit produk')),
              PopupMenuItem(value: 'delete', child: Text('Hapus produk')),
            ],
          ),
        ],
      ),
    );
  }
}

class ProductEditorPage extends StatefulWidget {
  const ProductEditorPage({super.key, this.product});

  final ProductModel? product;

  @override
  State<ProductEditorPage> createState() => _ProductEditorPageState();
}

class _ProductEditorPageState extends State<ProductEditorPage> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _description = TextEditingController();
  final _price = TextEditingController();
  final _stock = TextEditingController();
  final _picker = ImagePicker();
  List<CategoryModel> _categories = [];
  int? _categoryId;
  XFile? _image;
  Uint8List? _imageBytes;
  bool _removeImage = false;
  bool _loadingCategories = true;
  bool _saving = false;
  String? _categoryError;

  @override
  void initState() {
    super.initState();
    final product = widget.product;
    if (product != null) {
      _name.text = product.name;
      _description.text = product.description ?? '';
      _price.text = product.price.toStringAsFixed(2);
      _stock.text = '${product.stock}';
      _categoryId = product.categoryId;
    }
    _loadCategories();
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _price.dispose();
    _stock.dispose();
    super.dispose();
  }

  Future<void> _loadCategories() async {
    try {
      final categories = await context.read<AppState>().api.categories();
      if (mounted) setState(() => _categories = categories);
    } on ApiException catch (error) {
      if (mounted) setState(() => _categoryError = error.message);
    } finally {
      if (mounted) setState(() => _loadingCategories = false);
    }
  }

  Future<void> _pickImage() async {
    try {
      final file = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1800,
        maxHeight: 1800,
        imageQuality: 88,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (bytes.length > ApiConfig.maxImageBytes) {
        if (mounted) {
          showMessage(context, 'Ukuran gambar maksimal 5 MB.', isError: true);
        }
        return;
      }
      if (mounted) {
        setState(() {
          _image = file;
          _imageBytes = bytes;
          _removeImage = false;
        });
      }
    } catch (_) {
      if (mounted) {
        showMessage(context, 'Gambar tidak dapat dipilih.', isError: true);
      }
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final categoryId = _categoryId;
    if (categoryId == null) {
      showMessage(context, 'Pilih kategori produk.', isError: true);
      return;
    }
    setState(() => _saving = true);
    try {
      final price = double.parse(_price.text.trim().replaceAll(',', '.'));
      final stock = int.parse(_stock.text.trim());
      await context.read<AppState>().api.saveProduct(
        id: widget.product?.id,
        categoryId: categoryId,
        name: _name.text.trim(),
        description: _description.text.trim(),
        price: price,
        stock: stock,
        image: _image,
        removeImage: _removeImage,
      );
      if (!mounted) return;
      showMessage(
        context,
        widget.product == null
            ? 'Produk berhasil ditambahkan.'
            : 'Produk berhasil diperbarui.',
      );
      Navigator.of(context).pop(true);
    } on ApiException catch (error) {
      if (mounted) showMessage(context, error.message, isError: true);
    } catch (_) {
      if (mounted) {
        showMessage(
          context,
          'Produk gagal disimpan. Periksa kembali datanya.',
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final product = widget.product;
    return Scaffold(
      appBar: AppBar(
        title: Text(product == null ? 'Tambah produk' : 'Edit produk'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
          children: [
            _ImagePickerCard(
              localImageBytes: _imageBytes,
              remoteUrl: _removeImage ? null : product?.imageUrl,
              onPick: _saving ? null : _pickImage,
              onRemove: _imageBytes != null || product?.imageUrl != null
                  ? () => setState(() {
                      _image = null;
                      _imageBytes = null;
                      _removeImage = product?.imageUrl != null;
                    })
                  : null,
            ),
            const SizedBox(height: 19),
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Nama produk'),
              validator: (value) {
                final name = value?.trim() ?? '';
                return name.length >= 2 && name.length <= 150
                    ? null
                    : 'Nama produk harus berisi 2–150 karakter';
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _description,
              minLines: 3,
              maxLines: 5,
              decoration: const InputDecoration(
                labelText: 'Deskripsi',
                alignLabelWithHint: true,
              ),
              validator: (value) => (value?.length ?? 0) <= 5000
                  ? null
                  : 'Deskripsi maksimal 5000 karakter',
            ),
            const SizedBox(height: 12),
            if (_loadingCategories)
              const LinearProgressIndicator()
            else if (_categoryError != null)
              ErrorView(message: _categoryError!, onRetry: _loadCategories)
            else if (_categories.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Text('Buat kategori terlebih dahulu sebelum produk.'),
              )
            else
              DropdownButtonFormField<int>(
                initialValue: _categoryId,
                decoration: const InputDecoration(labelText: 'Kategori'),
                items: _categories
                    .map(
                      (category) => DropdownMenuItem<int>(
                        value: category.id,
                        child: Text(category.name),
                      ),
                    )
                    .toList(),
                onChanged: _saving
                    ? null
                    : (value) => setState(() => _categoryId = value),
                validator: (value) =>
                    value == null ? 'Pilih kategori produk' : null,
              ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _price,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Harga (Rp)',
                      prefixIcon: Icon(Icons.payments_outlined),
                    ),
                    validator: (value) {
                      final parsed = double.tryParse(
                        (value ?? '').trim().replaceAll(',', '.'),
                      );
                      return parsed != null &&
                              parsed > 0 &&
                              parsed <= 99999999.99
                          ? null
                          : 'Harga harus lebih dari 0';
                    },
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: TextFormField(
                    controller: _stock,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Stok',
                      prefixIcon: Icon(Icons.inventory_2_outlined),
                    ),
                    validator: (value) {
                      final parsed = int.tryParse((value ?? '').trim());
                      return parsed != null && parsed >= 0
                          ? null
                          : 'Stok harus bilangan bulat';
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),
            SizedBox(
              height: 52,
              child: FilledButton(
                onPressed: _saving || _loadingCategories || _categories.isEmpty
                    ? null
                    : _save,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.white,
                ),
                child: _saving
                    ? const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(
                            width: 19,
                            height: 19,
                            child: CircularProgressIndicator(
                              color: AppColors.white,
                              strokeWidth: 2,
                            ),
                          ),
                          SizedBox(width: 10),
                          Text('Menyimpan dan mengunggah...'),
                        ],
                      )
                    : const Text('Simpan produk'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ImagePickerCard extends StatelessWidget {
  const _ImagePickerCard({
    required this.localImageBytes,
    required this.remoteUrl,
    required this.onPick,
    required this.onRemove,
  });

  final Uint8List? localImageBytes;
  final String? remoteUrl;
  final VoidCallback? onPick;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(21),
          child: SizedBox(
            height: 210,
            width: double.infinity,
            child: localImageBytes != null
                ? Image.memory(localImageBytes!, fit: BoxFit.contain)
                : ProductImage(
                    url: remoteUrl,
                    background: const Color(0xFFEDEAF7),
                    padding: 14,
                  ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: onPick,
                icon: const Icon(Icons.add_photo_alternate_outlined),
                label: Text(
                  localImageBytes == null ? 'Pilih gambar' : 'Ganti gambar',
                ),
              ),
            ),
            if (onRemove != null) ...[
              const SizedBox(width: 8),
              IconButton.filledTonal(
                onPressed: onRemove,
                tooltip: 'Hapus gambar',
                icon: const Icon(Icons.delete_outline_rounded),
              ),
            ],
          ],
        ),
        const Padding(
          padding: EdgeInsets.only(left: 2),
          child: Text(
            'JPEG, PNG, atau WebP · Maksimal 5 MB',
            style: TextStyle(color: AppColors.secondaryText, fontSize: 11),
          ),
        ),
      ],
    );
  }
}
