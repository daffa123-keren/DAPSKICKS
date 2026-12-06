import 'package:image_picker/image_picker.dart';

import '../models/models.dart';
import 'api_client.dart';

class AuthSession {
  const AuthSession({required this.user, required this.token});

  final UserModel user;
  final String token;
}

class StoreApi {
  StoreApi({ApiClient? client}) : client = client ?? ApiClient();

  final ApiClient client;

  Future<AuthSession> login(String email, String password) async {
    final data = await client.request(
      'POST',
      '/auth/login',
      body: {'email': email, 'password': password},
      authorized: false,
    );
    return AuthSession(
      user: UserModel.fromJson(data['user']),
      token: data['token'] as String? ?? '',
    );
  }

  Future<void> register(String name, String email, String password) async {
    await client.request(
      'POST',
      '/auth/register',
      body: {'name': name, 'email': email, 'password': password},
      authorized: false,
    );
  }

  Future<UserModel> currentUser() async {
    final data = await client.request('GET', '/auth/me');
    return UserModel.fromJson(data['user']);
  }

  Future<List<CategoryModel>> categories() async {
    final data = await client.request('GET', '/categories');
    final items = data['categories'] is List ? data['categories'] as List : const [];
    return items.map(CategoryModel.fromJson).toList(growable: false);
  }

  Future<CategoryModel> category(int id) async {
    final data = await client.request('GET', '/categories/$id');
    return CategoryModel.fromJson(data['category']);
  }

  Future<CategoryModel> createCategory({
    required String name,
    String? description,
  }) async {
    final data = await client.request(
      'POST',
      '/categories',
      body: {'name': name, 'description': description},
    );
    return CategoryModel.fromJson(data['category']);
  }

  Future<CategoryModel> updateCategory({
    required int id,
    required String name,
    String? description,
  }) async {
    final data = await client.request(
      'PUT',
      '/categories/$id',
      body: {'name': name, 'description': description},
    );
    return CategoryModel.fromJson(data['category']);
  }

  Future<void> deleteCategory(int id) async {
    await client.request('DELETE', '/categories/$id');
  }

  Future<PageResult<ProductModel>> products({
    int page = 1,
    int limit = 20,
    String? search,
    int? categoryId,
  }) async {
    final query = <String, String>{'page': '$page', 'limit': '$limit'};
    if (search?.trim().isNotEmpty == true) query['q'] = search!.trim();
    if (categoryId != null) query['category_id'] = '$categoryId';
    final data = await client.request('GET', '/products', query: query);
    return PageResult<ProductModel>.fromJson(
      data,
      ProductModel.fromJson,
      listKey: 'products',
    );
  }

  Future<ProductModel> product(int id) async {
    final data = await client.request('GET', '/products/$id');
    return ProductModel.fromJson(data['product']);
  }

  Future<ProductModel> saveProduct({
    int? id,
    required int categoryId,
    required String name,
    required String description,
    required double price,
    required int stock,
    XFile? image,
    bool removeImage = false,
  }) async {
    final fields = <String, String>{
      'category_id': '$categoryId',
      'name': name,
      'description': description,
      'price': price.toStringAsFixed(2),
      'stock': '$stock',
    };
    final method = id == null ? 'POST' : 'PUT';
    final data = image != null
        ? await client.uploadProduct(
            method: method,
            productId: id,
            fields: fields,
            image: image,
          )
        : await client.request(
            method,
            id == null ? '/products' : '/products/$id',
            body: {...fields, if (removeImage) 'remove_image': true},
          );
    return ProductModel.fromJson(data['product']);
  }

  Future<void> deleteProduct(int id) async {
    await client.request('DELETE', '/products/$id');
  }

  Future<OrderModel> checkout(Map<int, int> quantities) async {
    final data = await client.request(
      'POST',
      '/orders',
      body: {
        'items': quantities.entries
            .map((entry) => {
                  'product_id': entry.key,
                  'quantity': entry.value,
                })
            .toList(growable: false),
      },
    );
    return OrderModel.fromJson(data['order']);
  }

  Future<PageResult<OrderModel>> orders({
    int page = 1,
    int limit = 20,
    String? status,
  }) async {
    final query = <String, String>{'page': '$page', 'limit': '$limit'};
    if (status != null) query['status'] = status;
    final data = await client.request('GET', '/orders', query: query);
    return PageResult<OrderModel>.fromJson(
      data,
      OrderModel.fromJson,
      listKey: 'orders',
    );
  }

  Future<OrderModel> order(int id) async {
    final data = await client.request('GET', '/orders/$id');
    return OrderModel.fromJson(data['order']);
  }

  Future<void> updateOrderStatus(int id, String status) async {
    await client.request(
      'PATCH',
      '/orders/$id/status',
      body: {'status': status},
    );
  }
}
