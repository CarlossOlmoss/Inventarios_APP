import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/product_model.dart';

class LocalStorageService {
  static const String _productsKey = 'products';

  Future<List<ProductModel>> _getAllProducts() async {
    final prefs = await SharedPreferences.getInstance();
    final String? data = prefs.getString(_productsKey);
    if (data == null) return [];
    final List<dynamic> list = jsonDecode(data);
    return list.map((e) => ProductModel.fromMap(e as Map<String, dynamic>)).toList();
  }

  Future<void> _saveAllProducts(List<ProductModel> products) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_productsKey, jsonEncode(products.map((p) => p.toMap()).toList()));
  }

  // Agregar producto
  Future<String> addProduct(ProductModel product) async {
    final products = await _getAllProducts();
    final id = DateTime.now().millisecondsSinceEpoch.toString();
    final newProduct = ProductModel(
      id: id,
      name: product.name,
      description: product.description,
      price: product.price,
      stock: product.stock,
      category: product.category,
      userId: product.userId,
      createdAt: product.createdAt,
    );
    products.add(newProduct);
    await _saveAllProducts(products);
    return id;
  }

  // Obtener productos por usuario (como Future, no Stream)
  Future<List<ProductModel>> getProductsByUser(String userId) async {
    final all = await _getAllProducts();
    final filtered = all.where((p) => p.userId == userId).toList();
    filtered.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return filtered;
  }

  // Actualizar producto
  Future<void> updateProduct(String productId, Map<String, dynamic> data) async {
    final products = await _getAllProducts();
    final index = products.indexWhere((p) => p.id == productId);
    if (index != -1) {
      final old = products[index];
      products[index] = ProductModel(
        id: old.id,
        name: data['name'] ?? old.name,
        description: data['description'] ?? old.description,
        price: (data['price'] ?? old.price).toDouble(),
        stock: data['stock'] ?? old.stock,
        category: data['category'] ?? old.category,
        userId: old.userId,
        createdAt: old.createdAt,
      );
      await _saveAllProducts(products);
    }
  }

  // Eliminar producto
  Future<void> deleteProduct(String productId) async {
    final products = await _getAllProducts();
    products.removeWhere((p) => p.id == productId);
    await _saveAllProducts(products);
  }

  // Estadísticas del inventario
  Future<Map<String, dynamic>> getStats(String userId) async {
    final products = await getProductsByUser(userId);
    int totalProducts = products.length;
    int totalStock = products.fold(0, (sum, p) => sum + p.stock);
    double totalValue = products.fold(0.0, (sum, p) => sum + (p.price * p.stock));
    int lowStock = products.where((p) => p.stock <= 5).length;

    return {
      'totalProducts': totalProducts,
      'totalStock': totalStock,
      'totalValue': totalValue,
      'lowStock': lowStock,
    };
  }
}
