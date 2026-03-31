import 'package:flutter/material.dart';
import '../services/local_storage_service.dart';

class CategoriesScreen extends StatefulWidget {
  final String userId;
  const CategoriesScreen({super.key, required this.userId});

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  final LocalStorageService _storageService = LocalStorageService();
  List<Map<String, dynamic>> _categories = [];
  bool _isLoading = true;

  // Categorías predefinidas para abarrotes
  final List<Map<String, dynamic>> _defaultCategories = [
    {'name': 'Abarrotes', 'icon': Icons.shopping_basket, 'color': Colors.orange},
    {'name': 'Bebidas', 'icon': Icons.local_drink, 'color': Colors.blue},
    {'name': 'Lácteos', 'icon': Icons.egg_alt, 'color': Colors.yellow.shade700},
    {'name': 'Carnes', 'icon': Icons.set_meal, 'color': Colors.red},
    {'name': 'Frutas y Verduras', 'icon': Icons.eco, 'color': Colors.green},
    {'name': 'Limpieza', 'icon': Icons.cleaning_services, 'color': Colors.cyan},
    {'name': 'Higiene Personal', 'icon': Icons.soap, 'color': Colors.purple},
    {'name': 'Snacks', 'icon': Icons.cookie, 'color': Colors.brown},
    {'name': 'Panadería', 'icon': Icons.bakery_dining, 'color': Colors.amber},
    {'name': 'General', 'icon': Icons.category, 'color': Colors.grey},
  ];

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    setState(() => _isLoading = true);
    final products = await _storageService.getProductsByUser(widget.userId);

    // Contar productos por categoría
    final Map<String, int> categoryCounts = {};
    for (var p in products) {
      categoryCounts[p.category] = (categoryCounts[p.category] ?? 0) + 1;
    }

    // Unir categorías predefinidas con las usadas en productos
    final Set<String> allCategoryNames = {
      ..._defaultCategories.map((c) => c['name'] as String),
      ...categoryCounts.keys,
    };

    final List<Map<String, dynamic>> result = [];
    for (var name in allCategoryNames) {
      final defaultCat = _defaultCategories.firstWhere(
        (c) => c['name'] == name,
        orElse: () => {'name': name, 'icon': Icons.label, 'color': Colors.indigo},
      );
      result.add({
        'name': name,
        'icon': defaultCat['icon'],
        'color': defaultCat['color'],
        'count': categoryCounts[name] ?? 0,
      });
    }

    result.sort((a, b) => (b['count'] as int).compareTo(a['count'] as int));

    if (mounted) setState(() { _categories = result; _isLoading = false; });
  }

  void _showCategoryDialog({Map<String, dynamic>? category}) {
    final controller = TextEditingController(text: category?['name'] ?? '');
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(children: [
          Icon(category == null ? Icons.add_circle : Icons.edit, color: Colors.indigo),
          const SizedBox(width: 8),
          Text(category == null ? 'Nueva Categoría' : 'Editar Categoría'),
        ]),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: controller,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'Nombre de la categoría',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.label),
            ),
            validator: (v) => v == null || v.trim().isEmpty ? 'Escribe un nombre' : null,
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.indigo, foregroundColor: Colors.white),
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              Navigator.pop(ctx);
              if (category != null) {
                await _renameCategory(category['name'], controller.text.trim());
              }
              _loadCategories();
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Text(category == null
                      ? '✅ Categoría "${controller.text.trim()}" lista para usar en productos'
                      : '✅ Categoría renombrada'),
                  backgroundColor: Colors.green,
                ));
              }
            },
            child: Text(category == null ? 'Agregar' : 'Guardar'),
          ),
        ],
      ),
    );
  }

  Future<void> _renameCategory(String oldName, String newName) async {
    final products = await _storageService.getProductsByUser(widget.userId);
    for (var p in products) {
      if (p.category == oldName) {
        await _storageService.updateProduct(p.id, {
          'name': p.name,
          'description': p.description,
          'price': p.price,
          'stock': p.stock,
          'category': newName,
        });
      }
    }
  }

  void _confirmDelete(Map<String, dynamic> category) {
    if ((category['count'] as int) > 0) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('⚠️ No puedes eliminar una categoría con productos asignados'),
        backgroundColor: Colors.orange,
      ));
      return;
    }
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar categoría'),
        content: Text('¿Eliminar "${category['name']}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          TextButton(
            onPressed: () { Navigator.pop(ctx); _loadCategories(); },
            child: const Text('Eliminar', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Categorías'),
        backgroundColor: Colors.indigo.shade100,
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _loadCategories, tooltip: 'Actualizar'),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Banner resumen
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.all(16),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Colors.indigo.shade400, Colors.indigo.shade700],
                      begin: Alignment.topLeft, end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _bannerStat('${_categories.length}', 'Categorías'),
                      _bannerStat(
                        '${_categories.where((c) => (c['count'] as int) > 0).length}',
                        'Con productos',
                      ),
                      _bannerStat(
                        '${_categories.fold(0, (s, c) => s + (c['count'] as int))}',
                        'Total productos',
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: _categories.length,
                    itemBuilder: (context, index) {
                      final cat = _categories[index];
                      final color = cat['color'] as Color;
                      final count = cat['count'] as int;
                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        elevation: 2,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          leading: CircleAvatar(
                            backgroundColor: color.withOpacity(0.15),
                            child: Icon(cat['icon'] as IconData, color: color),
                          ),
                          title: Text(cat['name'], style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text(
                            count == 0 ? 'Sin productos' : '$count producto${count != 1 ? 's' : ''}',
                            style: TextStyle(color: count == 0 ? Colors.grey : Colors.indigo),
                          ),
                          trailing: count > 0
                              ? Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: color.withOpacity(0.15),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text('$count', style: TextStyle(color: color, fontWeight: FontWeight.bold)),
                                )
                              : Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.edit, color: Colors.blue, size: 20),
                                      onPressed: () => _showCategoryDialog(category: cat),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete, color: Colors.red, size: 20),
                                      onPressed: () => _confirmDelete(cat),
                                    ),
                                  ],
                                ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showCategoryDialog(),
        icon: const Icon(Icons.add),
        label: const Text('Nueva'),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
      ),
    );
  }

  Widget _bannerStat(String value, String label) {
    return Column(children: [
      Text(value, style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
      Text(label, style: const TextStyle(color: Colors.white70, fontSize: 11)),
    ]);
  }
}