typedef JsonMap = Map<String, dynamic>;

JsonMap jsonMap(Object? value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) return Map<String, dynamic>.from(value);
  return <String, dynamic>{};
}

int intValue(Object? value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse('$value') ?? 0;
}

double doubleValue(Object? value) {
  if (value is num) return value.toDouble();
  return double.tryParse('$value') ?? 0;
}

DateTime? dateValue(Object? value) {
  if (value is! String || value.isEmpty) return null;
  return DateTime.tryParse(value);
}

class UserModel {
  const UserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
  });

  final int id;
  final String name;
  final String email;
  final String role;

  bool get isAdmin => role == 'admin';

  factory UserModel.fromJson(Object? source) {
    final json = jsonMap(source);
    return UserModel(
      id: intValue(json['id']),
      name: json['name'] as String? ?? '',
      email: json['email'] as String? ?? '',
      role: json['role'] as String? ?? 'customer',
    );
  }
}

class CategoryModel {
  const CategoryModel({
    required this.id,
    required this.name,
    this.description,
    this.createdAt,
  });

  final int id;
  final String name;
  final String? description;
  final DateTime? createdAt;

  factory CategoryModel.fromJson(Object? source) {
    final json = jsonMap(source);
    return CategoryModel(
      id: intValue(json['id']),
      name: json['name'] as String? ?? '',
      description: json['description'] as String?,
      createdAt: dateValue(json['created_at']),
    );
  }
}

class ProductModel {
  const ProductModel({
    required this.id,
    required this.categoryId,
    required this.name,
    required this.price,
    required this.stock,
    this.description,
    this.imageUrl,
    this.categoryName,
    this.createdAt,
  });

  final int id;
  final int categoryId;
  final String name;
  final String? description;
  final double price;
  final int stock;
  final String? imageUrl;
  final String? categoryName;
  final DateTime? createdAt;

  factory ProductModel.fromJson(Object? source) {
    final json = jsonMap(source);
    return ProductModel(
      id: intValue(json['id']),
      categoryId: intValue(json['category_id'] ?? json['categoryId']),
      name: json['name'] as String? ?? '',
      description: json['description'] as String?,
      price: doubleValue(json['price']),
      stock: intValue(json['stock']),
      imageUrl: json['image_url'] as String?,
      categoryName: json['category_name'] as String?,
      createdAt: dateValue(json['created_at']),
    );
  }
}

class OrderItemModel {
  const OrderItemModel({
    required this.productId,
    required this.quantity,
    required this.price,
    this.productName,
    this.imageUrl,
  });

  final int productId;
  final int quantity;
  final double price;
  final String? productName;
  final String? imageUrl;

  factory OrderItemModel.fromJson(Object? source) {
    final json = jsonMap(source);
    return OrderItemModel(
      productId: intValue(json['product_id']),
      quantity: intValue(json['quantity']),
      price: doubleValue(json['price']),
      productName: json['product_name'] as String?,
      imageUrl: json['image_url'] as String?,
    );
  }
}

class OrderModel {
  const OrderModel({
    required this.id,
    required this.userId,
    required this.totalPrice,
    required this.status,
    required this.items,
    this.customerName,
    this.createdAt,
  });

  final int id;
  final int userId;
  final double totalPrice;
  final String status;
  final List<OrderItemModel> items;
  final String? customerName;
  final DateTime? createdAt;

  factory OrderModel.fromJson(Object? source) {
    final json = jsonMap(source);
    final itemList = json['items'] is List ? json['items'] as List : const [];
    return OrderModel(
      id: intValue(json['id']),
      userId: intValue(json['user_id']),
      totalPrice: doubleValue(json['total_price']),
      status: json['status'] as String? ?? 'pending',
      customerName: json['customer_name'] as String?,
      createdAt: dateValue(json['created_at']),
      items: itemList.map(OrderItemModel.fromJson).toList(growable: false),
    );
  }
}

class PageResult<T> {
  const PageResult({
    required this.items,
    required this.page,
    required this.limit,
    required this.total,
  });

  final List<T> items;
  final int page;
  final int limit;
  final int total;

  factory PageResult.fromJson(
    Object? source,
    T Function(Object?) parseItem, {
    required String listKey,
  }) {
    final data = jsonMap(source);
    final pagination = jsonMap(data['pagination']);
    final list = data[listKey] is List ? data[listKey] as List : const [];
    return PageResult<T>(
      items: list.map(parseItem).toList(growable: false),
      page: intValue(pagination['page']),
      limit: intValue(pagination['limit']),
      total: intValue(pagination['total']),
    );
  }
}
