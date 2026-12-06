import 'package:flutter/foundation.dart';

import '../models/models.dart';
import 'api_client.dart';
import 'store_api.dart';

class CartLine {
  const CartLine({required this.product, required this.quantity});

  final ProductModel product;
  final int quantity;

  double get total => product.price * quantity;

  CartLine withQuantity(int value) => CartLine(product: product, quantity: value);
}

class AppState extends ChangeNotifier {
  AppState() : api = StoreApi() {
    api.client.onUnauthorized = _expireSession;
  }

  final StoreApi api;
  final Map<int, CartLine> _cart = {};
  UserModel? user;
  bool isLoading = true;
  String? startupError;

  Map<int, CartLine> get cart => Map.unmodifiable(_cart);
  int get cartCount =>
      _cart.values.fold(0, (total, line) => total + line.quantity);
  double get cartTotal =>
      _cart.values.fold(0, (total, line) => total + line.total);

  Future<void> restoreSession() async {
    isLoading = true;
    startupError = null;
    notifyListeners();
    try {
      if (await api.client.readToken() == null) return;
      user = await api.currentUser();
    } on ApiException catch (error) {
      if (error.statusCode != 401) startupError = error.message;
    } catch (_) {
      startupError = 'Tidak dapat memeriksa sesi. Periksa koneksi backend.';
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> login(String email, String password) async {
    final session = await api.login(email, password);
    if (session.token.isEmpty) {
      throw const ApiException('Backend tidak mengirim token login.');
    }
    await api.client.saveToken(session.token);
    user = session.user;
    _cart.clear();
    startupError = null;
    notifyListeners();
  }

  Future<void> register(String name, String email, String password) =>
      api.register(name, email, password);

  Future<void> logout() async {
    await api.client.clearToken();
    user = null;
    _cart.clear();
    startupError = null;
    isLoading = false;
    notifyListeners();
  }

  void addToCart(ProductModel product, {int quantity = 1}) {
    final current = _cart[product.id]?.quantity ?? 0;
    if (product.stock < 1 || current + quantity > product.stock) {
      throw StateError('Jumlah melebihi stok yang tersedia.');
    }
    _cart[product.id] = CartLine(
      product: product,
      quantity: current + quantity,
    );
    notifyListeners();
  }

  void setCartQuantity(int productId, int quantity) {
    final line = _cart[productId];
    if (line == null) return;
    if (quantity < 1) {
      _cart.remove(productId);
    } else if (quantity <= line.product.stock) {
      _cart[productId] = line.withQuantity(quantity);
    } else {
      throw StateError('Jumlah melebihi stok yang tersedia.');
    }
    notifyListeners();
  }

  void removeFromCart(int productId) {
    _cart.remove(productId);
    notifyListeners();
  }

  Future<OrderModel> checkout() async {
    if (_cart.isEmpty) throw const ApiException('Keranjang masih kosong.');
    final order = await api.checkout({
      for (final entry in _cart.entries) entry.key: entry.value.quantity,
    });
    _cart.clear();
    notifyListeners();
    return order;
  }

  void _expireSession() {
    if (user == null) return;
    user = null;
    _cart.clear();
    notifyListeners();
  }

  @override
  void dispose() {
    api.client.close();
    super.dispose();
  }
}
