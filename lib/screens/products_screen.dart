import 'package:flutter/material.dart';
import '../models/product_model.dart';
import '../services/local_storage_service.dart';

class ProductsScreen extends StatefulWidget {
  final String userId;

  const ProductsScreen({super.key, required this.userId});

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  final LocalStorageService _storageService = LocalStorageService();
  final _formKey = GlobalKey<FormState>();

  List<ProductModel> _products = [];
  List<ProductModel> _filteredProducts = [];
  bool _isLoading = true;

  // Búsqueda y filtros
  final _searchController = TextEditingController();
  String _selectedCategory = 'Todas';
  String _sortBy = 'Nombre';
  bool _showFilters = false;
  List<String> _categories = ['Todas'];

  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _priceController = TextEditingController();
  final _stockController = TextEditingController();
  final _categoryController = TextEditingController(text: 'General');

  bool _isEditing = false;
  String? _editingProductId;

  @override
  void initState() {
    super.initState();
    _loadProducts();
    _searchController.addListener(_applyFilters);
  }

  Future<void> _loadProducts() async {
    setState(() => _isLoading = true);
    final products = await _storageService.getProductsByUser(widget.userId);
    if (mounted) {
      // Extraer categorías únicas
      final cats = ['Todas', ...{...products.map((p) => p.category)}];
      setState(() {
        _products = products;
        _categories = cats;
        _isLoading = false;
      });
      _applyFilters();
    }
  }

  void _applyFilters() {
    final query = _searchController.text.toLowerCase().trim();
    List<ProductModel> result = [..._products];

    // Filtro por búsqueda
    if (query.isNotEmpty) {
      result = result.where((p) =>
        p.name.toLowerCase().contains(query) ||
        p.description.toLowerCase().contains(query) ||
        p.category.toLowerCase().contains(query)
      ).toList();
    }

    // Filtro por categoría
    if (_selectedCategory != 'Todas') {
      result = result.where((p) => p.category == _selectedCategory).toList();
    }

    // Ordenar
    switch (_sortBy) {
      case 'Nombre':
        result.sort((a, b) => a.name.compareTo(b.name));
        break;
      case 'Precio ↑':
        result.sort((a, b) => a.price.compareTo(b.price));
        break;
      case 'Precio ↓':
        result.sort((a, b) => b.price.compareTo(a.price));
        break;
      case 'Stock ↑':
        result.sort((a, b) => a.stock.compareTo(b.stock));
        break;
      case 'Stock ↓':
        result.sort((a, b) => b.stock.compareTo(a.stock));
        break;
      case 'Más reciente':
        result.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        break;
    }

    if (mounted) setState(() => _filteredProducts = result);
  }

  void _showProductDialog({ProductModel? product}) {
    if (product != null) {
      _isEditing = true;
      _editingProductId = product.id;
      _nameController.text = product.name;
      _descriptionController.text = product.description;
      _priceController.text = product.price.toString();
      _stockController.text = product.stock.toString();
      _categoryController.text = product.category;
    } else {
      _isEditing = false;
      _editingProductId = null;
      _nameController.clear();
      _descriptionController.clear();
      _priceController.clear();
      _stockController.clear();
      _categoryController.text = 'General';
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(_isEditing ? 'Editar Producto' : 'Nuevo Producto'),
        content: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Nombre del producto *',
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) => v == null || v.isEmpty ? 'Requerido' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _descriptionController,
                  decoration: const InputDecoration(
                    labelText: 'Descripción',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 2,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _priceController,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(
                          labelText: 'Precio *',
                          border: OutlineInputBorder(),
                          prefixText: '\$',
                        ),
                        validator: (v) {
                          if (v == null || v.isEmpty) return 'Requerido';
                          if (double.tryParse(v) == null) return 'Número inválido';
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _stockController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Stock *',
                          border: OutlineInputBorder(),
                        ),
                        validator: (v) {
                          if (v == null || v.isEmpty) return 'Requerido';
                          if (int.tryParse(v) == null) return 'Número inválido';
                          return null;
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _categoryController,
                  decoration: const InputDecoration(
                    labelText: 'Categoría',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: _guardarProducto,
            style: ElevatedButton.styleFrom(
                backgroundColor: Colors.indigo, foregroundColor: Colors.white),
            child: Text(_isEditing ? 'Actualizar' : 'Guardar'),
          ),
        ],
      ),
    );
  }

  Future<void> _guardarProducto() async {
    if (!_formKey.currentState!.validate()) return;

    final product = ProductModel(
      id: _editingProductId ?? '',
      name: _nameController.text.trim(),
      description: _descriptionController.text.trim(),
      price: double.parse(_priceController.text),
      stock: int.parse(_stockController.text),
      category: _categoryController.text.trim().isEmpty
          ? 'General'
          : _categoryController.text.trim(),
      userId: widget.userId,
      createdAt: DateTime.now(),
    );

    final nav = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final wasEditing = _isEditing;

    try {
      if (_isEditing && _editingProductId != null) {
        await _storageService.updateProduct(_editingProductId!, product.toMap());
      } else {
        await _storageService.addProduct(product);
      }
      if (mounted) {
        nav.pop();
        _loadProducts();
        messenger.showSnackBar(SnackBar(
          content: Text(wasEditing ? '✅ Producto actualizado' : '✅ Producto agregado'),
          backgroundColor: Colors.green,
        ));
      }
    } catch (e) {
      if (mounted) {
        messenger.showSnackBar(SnackBar(
          content: Text('Error: ${e.toString()}'),
          backgroundColor: Colors.red,
        ));
      }
    }
  }

  void _confirmarEliminar(String productId, String productName) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar producto'),
        content: Text('¿Estás seguro de eliminar "$productName"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () async {
              final nav = Navigator.of(context);
              final messenger = ScaffoldMessenger.of(this.context);
              await _storageService.deleteProduct(productId);
              if (mounted) {
                nav.pop();
                _loadProducts();
                messenger.showSnackBar(const SnackBar(
                  content: Text('🗑️ Producto eliminado'),
                  backgroundColor: Colors.orange,
                ));
              }
            },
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
        title: const Text('Mis Productos'),
        backgroundColor: Colors.indigo.shade100,
        actions: [
          IconButton(
            icon: Icon(_showFilters ? Icons.filter_list_off : Icons.filter_list),
            onPressed: () => setState(() => _showFilters = !_showFilters),
            tooltip: 'Filtros',
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadProducts,
            tooltip: 'Actualizar',
          ),
        ],
      ),
      body: Column(
        children: [
          // Barra de búsqueda
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Buscar por nombre, descripción o categoría...',
                prefixIcon: const Icon(Icons.search, color: Colors.indigo),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          _applyFilters();
                        },
                      )
                    : null,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Colors.indigo, width: 2),
                ),
                filled: true,
                fillColor: Colors.grey.shade50,
              ),
            ),
          ),

          // Panel de filtros expandible
          AnimatedCrossFade(
            firstChild: const SizedBox.shrink(),
            secondChild: Container(
              margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.indigo.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.indigo.shade100),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Filtrar por categoría:',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.indigo)),
                  const SizedBox(height: 8),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: _categories.map((cat) {
                        final selected = _selectedCategory == cat;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: FilterChip(
                            label: Text(cat, style: TextStyle(
                              fontSize: 12,
                              color: selected ? Colors.white : Colors.indigo,
                            )),
                            selected: selected,
                            onSelected: (_) {
                              setState(() => _selectedCategory = cat);
                              _applyFilters();
                            },
                            backgroundColor: Colors.white,
                            selectedColor: Colors.indigo,
                            checkmarkColor: Colors.white,
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text('Ordenar por:',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.indigo)),
                  const SizedBox(height: 8),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: ['Nombre', 'Precio ↑', 'Precio ↓', 'Stock ↑', 'Stock ↓', 'Más reciente']
                          .map((opt) {
                        final selected = _sortBy == opt;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(opt, style: TextStyle(
                              fontSize: 12,
                              color: selected ? Colors.white : Colors.indigo,
                            )),
                            selected: selected,
                            onSelected: (_) {
                              setState(() => _sortBy = opt);
                              _applyFilters();
                            },
                            backgroundColor: Colors.white,
                            selectedColor: Colors.indigo,
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ),
            ),
            crossFadeState: _showFilters ? CrossFadeState.showSecond : CrossFadeState.showFirst,
            duration: const Duration(milliseconds: 250),
          ),

          // Contador de resultados
          if (!_isLoading)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: Row(
                children: [
                  Text(
                    _filteredProducts.length == _products.length
                        ? '${_products.length} productos'
                        : '${_filteredProducts.length} de ${_products.length} productos',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                  ),
                  if (_selectedCategory != 'Todas' || _searchController.text.isNotEmpty)
                    TextButton(
                      onPressed: () {
                        _searchController.clear();
                        setState(() { _selectedCategory = 'Todas'; _sortBy = 'Nombre'; });
                        _applyFilters();
                      },
                      child: const Text('Limpiar filtros', style: TextStyle(fontSize: 12)),
                    ),
                ],
              ),
            ),

          // Lista de productos
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _products.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.inventory_2, size: 80, color: Colors.grey),
                            const SizedBox(height: 16),
                            const Text('No hay productos registrados',
                                style: TextStyle(fontSize: 16, color: Colors.grey)),
                            const SizedBox(height: 8),
                            ElevatedButton.icon(
                              onPressed: () => _showProductDialog(),
                              icon: const Icon(Icons.add),
                              label: const Text('Agregar primer producto'),
                              style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.indigo, foregroundColor: Colors.white),
                            ),
                          ],
                        ),
                      )
                    : _filteredProducts.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.search_off, size: 60, color: Colors.grey.shade400),
                                const SizedBox(height: 12),
                                Text('Sin resultados para "${_searchController.text}"',
                                    style: TextStyle(color: Colors.grey.shade600)),
                                const SizedBox(height: 8),
                                TextButton(
                                  onPressed: () {
                                    _searchController.clear();
                                    setState(() => _selectedCategory = 'Todas');
                                    _applyFilters();
                                  },
                                  child: const Text('Limpiar búsqueda'),
                                ),
                              ],
                            ),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.all(12),
                            itemCount: _filteredProducts.length,
                            itemBuilder: (context, index) {
                              final p = _filteredProducts[index];
                              return Card(
                                margin: const EdgeInsets.only(bottom: 12),
                                elevation: 3,
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12)),
                                child: ListTile(
                                  contentPadding: const EdgeInsets.all(12),
                                  title: Text(p.name,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.bold, fontSize: 16)),
                                  subtitle: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      if (p.description.isNotEmpty)
                                        Padding(
                                          padding: const EdgeInsets.only(bottom: 4),
                                          child: Text(p.description,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(color: Colors.grey)),
                                        ),
                                      const SizedBox(height: 4),
                                      Text('Categoría: ${p.category}',
                                          style: const TextStyle(
                                              fontSize: 12, color: Colors.blueGrey)),
                                      const SizedBox(height: 6),
                                      Row(
                                        children: [
                                          Chip(
                                            label: Text('\$${p.price.toStringAsFixed(2)}',
                                                style: const TextStyle(
                                                    color: Colors.white, fontSize: 12)),
                                            backgroundColor: Colors.green,
                                            padding: EdgeInsets.zero,
                                            visualDensity: VisualDensity.compact,
                                          ),
                                          const SizedBox(width: 8),
                                          Chip(
                                            label: Text('Stock: ${p.stock}',
                                                style: const TextStyle(fontSize: 12)),
                                            backgroundColor: p.stock > 10
                                                ? Colors.blue.shade100
                                                : (p.stock > 0
                                                    ? Colors.orange.shade100
                                                    : Colors.red.shade100),
                                            padding: EdgeInsets.zero,
                                            visualDensity: VisualDensity.compact,
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        icon: const Icon(Icons.edit, color: Colors.blue),
                                        onPressed: () => _showProductDialog(product: p),
                                        tooltip: 'Editar',
                                      ),
                                      IconButton(
                                        icon: const Icon(Icons.delete, color: Colors.red),
                                        onPressed: () => _confirmarEliminar(p.id, p.name),
                                        tooltip: 'Eliminar',
                                      ),
                                    ],
                                  ),
                                  isThreeLine: true,
                                ),
                              );
                            },
                          ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showProductDialog(),
        icon: const Icon(Icons.add),
        label: const Text('Nuevo'),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
      ),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    _nameController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    _stockController.dispose();
    _categoryController.dispose();
    super.dispose();
  }
}