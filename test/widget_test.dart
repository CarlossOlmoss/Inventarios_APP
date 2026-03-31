import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventario_tiendas/main.dart';  

void main() {
  testWidgets('Pantalla de registro muestra elementos principales', (WidgetTester tester) async {
    await tester.pumpWidget(const MiAppProyecto());  
    await tester.pumpAndSettle();

    expect(find.text('Sistema de Inventario'), findsOneWidget);
    expect(find.byIcon(Icons.person), findsOneWidget);
    expect(find.byIcon(Icons.email), findsOneWidget);
    expect(find.byIcon(Icons.lock), findsOneWidget);
    expect(find.byType(Checkbox), findsOneWidget);
  });
}