import 'package:flutter/material.dart';
import '../services/local_storage_service.dart';
import '../models/product_model.dart';
import '../services/pdf_service.dart'; // Ahora sí se usa

class ReportsScreen extends StatefulWidget {
  final String userId;
  const ReportsScreen({super.key, required this.userId});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  final LocalStorageService _storageService = LocalStorageService();
  List<ProductModel> _products = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    final products = await _storageService.getProductsByUser(widget.userId);
    if (mounted) {
      setState(() {
        _products = products;
        _isLoading = false;
      });
    }
  }

  Map<String, int> get _categoryStockMap {
    final map = <String, int>{};
    for (var p in _products) {
      map[p.category] = (map[p.category] ?? 0) + p.stock;
    }
    return map;
  }

  List<ProductModel> get _lowStockProducts =>
      _products.where((p) => p.stock <= 5).toList()
        ..sort((a, b) => a.stock.compareTo(b.stock));

  double get _totalValue =>
      _products.fold(0.0, (s, p) => s + p.price * p.stock);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Reportes'),
        backgroundColor: Colors.indigo.shade100,
        actions: [
          // BOTÓN DE REFRESCAR
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadData,
          ),
          // BOTÓN DE PDF INTEGRADO
          IconButton(
            icon: const Icon(Icons.picture_as_pdf),
            tooltip: 'Exportar PDF',
            onPressed: _products.isEmpty
                ? null
                : () => PdfService.generateInventoryReport(
                      context: context,
                      products: _products,
                      username: 'Mi Tienda',
                    ),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _products.isEmpty
              ? const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.bar_chart, size: 80, color: Colors.grey),
                      SizedBox(height: 12),
                      Text('Sin datos para reportar',
                          style: TextStyle(color: Colors.grey, fontSize: 16)),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadData,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _sectionTitle('Resumen General', Icons.dashboard),
                        const SizedBox(height: 10),
                        Row(children: [
                          Expanded(
                              child: _summaryCard('Productos',
                                  '${_products.length}', Icons.inventory_2, Colors.blue)),
                          const SizedBox(width: 10),
                          Expanded(
                              child: _summaryCard(
                                  'Stock Total',
                                  '${_products.fold(0, (s, p) => s + p.stock)}',
                                  Icons.layers,
                                  Colors.teal)),
                        ]),
                        const SizedBox(height: 10),
                        Row(children: [
                          Expanded(
                              child: _summaryCard(
                                  'Valor Total',
                                  '\$${_totalValue.toStringAsFixed(2)}',
                                  Icons.attach_money,
                                  Colors.green)),
                          const SizedBox(width: 10),
                          Expanded(
                              child: _summaryCard(
                                  'Stock Bajo',
                                  '${_lowStockProducts.length}',
                                  Icons.warning_amber,
                                  _lowStockProducts.isEmpty
                                      ? Colors.grey
                                      : Colors.red)),
                        ]),
                        const SizedBox(height: 24),
                        _sectionTitle('Stock por Categoría', Icons.bar_chart),
                        const SizedBox(height: 12),
                        Card(
                          elevation: 3,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14)),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: _buildBarChart(),
                          ),
                        ),
                        const SizedBox(height: 24),
                        _sectionTitle('⚠️ Alertas de Stock Bajo',
                            Icons.notification_important,
                            color: _lowStockProducts.isEmpty
                                ? Colors.grey
                                : Colors.red),
                        const SizedBox(height: 10),
                        _lowStockProducts.isEmpty
                            ? Card(
                                color: Colors.green.shade50,
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12)),
                                child: const Padding(
                                  padding: EdgeInsets.all(16),
                                  child: Row(children: [
                                    Icon(Icons.check_circle,
                                        color: Colors.green),
                                    SizedBox(width: 10),
                                    Text(
                                        '¡Todos los productos tienen stock suficiente!',
                                        style: TextStyle(color: Colors.green)),
                                  ]),
                                ),
                              )
                            : Column(
                                children: _lowStockProducts
                                    .map((p) => _lowStockCard(p))
                                    .toList(),
                              ),
                        const SizedBox(height: 24),
                        _sectionTitle('Top 5 — Mayor Valor en Inventario',
                            Icons.emoji_events),
                        const SizedBox(height: 10),
                        ..._buildTop5(),
                        const SizedBox(height: 16),
                      ],
                    ),
                  ),
                ),
    );
  }

  // --- Widgets auxiliares (Se mantienen igual) ---
  Widget _sectionTitle(String title, IconData icon, {Color? color}) {
    return Row(children: [
      Icon(icon, color: color ?? Colors.indigo, size: 20),
      const SizedBox(width: 8),
      Text(title,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: color ?? Colors.black87,
          )),
    ]);
  }

  Widget _summaryCard(String label, String value, IconData icon, Color color) {
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(children: [
          CircleAvatar(
            backgroundColor: color.withOpacity(0.15),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
              child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(value,
                  style: TextStyle(
                      fontSize: 16, fontWeight: FontWeight.bold, color: color)),
              Text(label,
                  style: const TextStyle(fontSize: 11, color: Colors.grey)),
            ],
          )),
        ]),
      ),
    );
  }

  Widget _buildBarChart() {
    final data = _categoryStockMap;
    if (data.isEmpty) return const Text('Sin datos');
    final maxVal = data.values.reduce((a, b) => a > b ? a : b);
    final colors = [
      Colors.indigo,
      Colors.teal,
      Colors.orange,
      Colors.green,
      Colors.red,
      Colors.purple,
      Colors.brown
    ];

    return Column(
      children: data.entries.toList().asMap().entries.map((entry) {
        final i = entry.key;
        final cat = entry.value.key;
        final val = entry.value.value;
        final color = colors[i % colors.length];
        final pct = maxVal > 0 ? val / maxVal : 0.0;

        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Row(children: [
            SizedBox(
                width: 110,
                child: Text(cat,
                    style: const TextStyle(fontSize: 12),
                    overflow: TextOverflow.ellipsis)),
            Expanded(
              child: Stack(children: [
                Container(
                    height: 22,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(6),
                    )),
                FractionallySizedBox(
                  widthFactor: pct.toDouble(),
                  child: Container(
                      height: 22,
                      decoration: BoxDecoration(
                        color: color.withOpacity(0.8),
                        borderRadius: BorderRadius.circular(6),
                      )),
                ),
              ]),
            ),
            const SizedBox(width: 8),
            Text('$val',
                style: TextStyle(
                    fontSize: 12, fontWeight: FontWeight.bold, color: color)),
          ]),
        );
      }).toList(),
    );
  }

  Widget _lowStockCard(ProductModel p) {
    final urgency = p.stock == 0
        ? Colors.red
        : (p.stock <= 2 ? Colors.orange : Colors.amber);
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: urgency.withOpacity(0.5)),
      ),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: urgency.withOpacity(0.15),
          child: Icon(
              p.stock == 0 ? Icons.remove_shopping_cart : Icons.warning_amber,
              color: urgency),
        ),
        title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle:
            Text('Categoría: ${p.category}  •  \$${p.price.toStringAsFixed(2)}'),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
              color: urgency.withOpacity(0.15),
              borderRadius: BorderRadius.circular(20)),
          child: Text(
            p.stock == 0 ? 'AGOTADO' : 'Stock: ${p.stock}',
            style: TextStyle(
                color: urgency, fontWeight: FontWeight.bold, fontSize: 12),
          ),
        ),
      ),
    );
  }

  List<Widget> _buildTop5() {
    final sorted = [..._products]
      ..sort((a, b) => (b.price * b.stock).compareTo(a.price * a.stock));
    final top = sorted.take(5).toList();
    return top.asMap().entries.map((e) {
      final i = e.key;
      final p = e.value;
      final medals = ['🥇', '🥈', '🥉', '4️⃣', '5️⃣'];
      return Card(
        margin: const EdgeInsets.only(bottom: 8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        child: ListTile(
          leading: Text(medals[i], style: const TextStyle(fontSize: 24)),
          title:
              Text(p.name, style: const TextStyle(fontWeight: FontWeight.bold)),
          subtitle: Text('${p.stock} uds × \$${p.price.toStringAsFixed(2)}'),
          trailing: Text(
            '\$${(p.price * p.stock).toStringAsFixed(2)}',
            style: const TextStyle(
                fontWeight: FontWeight.bold, color: Colors.green, fontSize: 14),
          ),
        ),
      );
    }).toList();
  }
}