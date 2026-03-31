import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../models/product_model.dart';

class PdfService {
  static Future<void> generateInventoryReport({
    required BuildContext context,
    required List<ProductModel> products,
    required String username,
  }) async {
    final pdf = pw.Document();
    final now = DateTime.now();
    final dateStr = DateFormat('dd/MM/yyyy HH:mm').format(now);

    // Calcular stats
    final totalStock = products.fold(0, (s, p) => s + p.stock);
    final totalValue = products.fold(0.0, (s, p) => s + p.price * p.stock);
    final lowStock = products.where((p) => p.stock <= 5).toList();

    // Agrupar por categoría
    final Map<String, List<ProductModel>> byCategory = {};
    for (var p in products) {
      byCategory.putIfAbsent(p.category, () => []).add(p);
    }

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        header: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text('REPORTE DE INVENTARIO',
                        style: pw.TextStyle(
                          fontSize: 20,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.indigo700,
                        )),
                    pw.Text('Sistema de Inventario — Tienda de Abarrotes',
                        style: const pw.TextStyle(fontSize: 11, color: PdfColors.grey700)),
                  ],
                ),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text('Generado: $dateStr',
                        style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey600)),
                    pw.Text('Usuario: $username',
                        style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey600)),
                  ],
                ),
              ],
            ),
            pw.Divider(color: PdfColors.indigo700, thickness: 2),
            pw.SizedBox(height: 4),
          ],
        ),
        footer: (context) => pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text('Sistema de Inventario v1.0.0',
                style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey500)),
            pw.Text('Página ${context.pageNumber} de ${context.pagesCount}',
                style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey500)),
          ],
        ),
        build: (context) => [
          // --- Resumen ejecutivo ---
          pw.Text('Resumen General',
              style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold, color: PdfColors.indigo700)),
          pw.SizedBox(height: 10),
          pw.Row(
            children: [
              _statBox('Total Productos', '${products.length}', PdfColors.blue700),
              pw.SizedBox(width: 10),
              _statBox('Stock Total', '$totalStock unidades', PdfColors.teal700),
              pw.SizedBox(width: 10),
              _statBox('Valor Total', '\$${totalValue.toStringAsFixed(2)}', PdfColors.green700),
              pw.SizedBox(width: 10),
              _statBox('Stock Bajo', '${lowStock.length} productos',
                  lowStock.isEmpty ? PdfColors.grey600 : PdfColors.red700),
            ],
          ),
          pw.SizedBox(height: 20),

          // --- Alertas stock bajo ---
          if (lowStock.isNotEmpty) ...[
            pw.Container(
              padding: const pw.EdgeInsets.all(10),
              decoration: pw.BoxDecoration(
                color: PdfColors.red50,
                border: pw.Border.all(color: PdfColors.red300),
                borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text('⚠ ALERTAS DE STOCK BAJO (≤5 unidades)',
                      style: pw.TextStyle(
                          fontSize: 12, fontWeight: pw.FontWeight.bold, color: PdfColors.red700)),
                  pw.SizedBox(height: 8),
                  pw.Table(
                    border: pw.TableBorder.all(color: PdfColors.red200),
                    children: [
                      pw.TableRow(
                        decoration: const pw.BoxDecoration(color: PdfColors.red100),
                        children: ['Producto', 'Categoría', 'Stock', 'Precio']
                            .map((h) => pw.Padding(
                                  padding: const pw.EdgeInsets.all(6),
                                  child: pw.Text(h,
                                      style: pw.TextStyle(
                                          fontWeight: pw.FontWeight.bold, fontSize: 10)),
                                ))
                            .toList(),
                      ),
                      ...lowStock.map((p) => pw.TableRow(
                            children: [
                              _cell(p.name),
                              _cell(p.category),
                              _cell(p.stock == 0 ? 'AGOTADO' : '${p.stock}',
                                  color: p.stock == 0 ? PdfColors.red700 : PdfColors.orange700),
                              _cell('\$${p.price.toStringAsFixed(2)}'),
                            ],
                          )),
                    ],
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 20),
          ],

          // --- Inventario por categoría ---
          pw.Text('Inventario Completo por Categoría',
              style: pw.TextStyle(
                  fontSize: 14, fontWeight: pw.FontWeight.bold, color: PdfColors.indigo700)),
          pw.SizedBox(height: 10),

          ...byCategory.entries.map((entry) {
            final catProducts = entry.value;
            final catValue = catProducts.fold(0.0, (s, p) => s + p.price * p.stock);
            final catStock = catProducts.fold(0, (s, p) => s + p.stock);

            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: const pw.BoxDecoration(color: PdfColors.indigo50),
                  child: pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text(entry.key,
                          style: pw.TextStyle(
                              fontWeight: pw.FontWeight.bold,
                              fontSize: 11,
                              color: PdfColors.indigo700)),
                      pw.Text(
                          '${catProducts.length} productos  •  Stock: $catStock  •  Valor: \$${catValue.toStringAsFixed(2)}',
                          style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
                    ],
                  ),
                ),
                pw.Table(
                  border: pw.TableBorder.all(color: PdfColors.grey300),
                  columnWidths: {
                    0: const pw.FlexColumnWidth(3),
                    1: const pw.FlexColumnWidth(2),
                    2: const pw.FlexColumnWidth(1.2),
                    3: const pw.FlexColumnWidth(1.2),
                    4: const pw.FlexColumnWidth(1.5),
                  },
                  children: [
                    pw.TableRow(
                      decoration: const pw.BoxDecoration(color: PdfColors.grey200),
                      children: ['Nombre', 'Descripción', 'Precio', 'Stock', 'Valor Total']
                          .map((h) => pw.Padding(
                                padding: const pw.EdgeInsets.all(5),
                                child: pw.Text(h,
                                    style: pw.TextStyle(
                                        fontWeight: pw.FontWeight.bold, fontSize: 9)),
                              ))
                          .toList(),
                    ),
                    ...catProducts.map((p) => pw.TableRow(
                          children: [
                            _cell(p.name),
                            _cell(p.description.isEmpty ? '—' : p.description),
                            _cell('\$${p.price.toStringAsFixed(2)}'),
                            _cell('${p.stock}',
                                color: p.stock == 0
                                    ? PdfColors.red700
                                    : (p.stock <= 5 ? PdfColors.orange700 : null)),
                            _cell('\$${(p.price * p.stock).toStringAsFixed(2)}',
                                color: PdfColors.green700),
                          ],
                        )),
                  ],
                ),
                pw.SizedBox(height: 14),
              ],
            );
          }),

          // --- Top 5 ---
          pw.Text('Top 5 — Productos de Mayor Valor',
              style: pw.TextStyle(
                  fontSize: 14, fontWeight: pw.FontWeight.bold, color: PdfColors.indigo700)),
          pw.SizedBox(height: 8),
          pw.Table(
            border: pw.TableBorder.all(color: PdfColors.grey300),
            children: [
              pw.TableRow(
                decoration: const pw.BoxDecoration(color: PdfColors.indigo700),
                children: ['#', 'Producto', 'Categoría', 'Stock', 'Valor']
                    .map((h) => pw.Padding(
                          padding: const pw.EdgeInsets.all(6),
                          child: pw.Text(h,
                              style: pw.TextStyle(
                                  fontWeight: pw.FontWeight.bold,
                                  fontSize: 10,
                                  color: PdfColors.white)),
                        ))
                    .toList(),
              ),
              ...([...products]
                    ..sort((a, b) =>
                        (b.price * b.stock).compareTo(a.price * a.stock)))
                  .take(5)
                  .toList()
                  .asMap()
                  .entries
                  .map((e) => pw.TableRow(
                        decoration: pw.BoxDecoration(
                            color: e.key.isEven ? PdfColors.grey50 : PdfColors.white),
                        children: [
                          _cell('${e.key + 1}'),
                          _cell(e.value.name),
                          _cell(e.value.category),
                          _cell('${e.value.stock}'),
                          _cell('\$${(e.value.price * e.value.stock).toStringAsFixed(2)}',
                              color: PdfColors.green700),
                        ],
                      )),
            ],
          ),
        ],
      ),
    );

    // Mostrar preview/compartir
    await Printing.layoutPdf(
      onLayout: (format) async => pdf.save(),
      name: 'Reporte_Inventario_${DateFormat('yyyyMMdd_HHmm').format(now)}.pdf',
    );
  }

  static pw.Widget _statBox(String label, String value, PdfColor color) {
    return pw.Expanded(
      child: pw.Container(
        padding: const pw.EdgeInsets.all(10),
        decoration: pw.BoxDecoration(
          border: pw.Border.all(color: color),
          borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(value,
                style: pw.TextStyle(
                    fontSize: 13, fontWeight: pw.FontWeight.bold, color: color)),
            pw.Text(label,
                style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600)),
          ],
        ),
      ),
    );
  }

  static pw.Widget _cell(String text, {PdfColor? color}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(5),
      child: pw.Text(text,
          style: pw.TextStyle(
              fontSize: 9, color: color, fontWeight: color != null ? pw.FontWeight.bold : null)),
    );
  }
}