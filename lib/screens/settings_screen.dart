import 'package:flutter/material.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/local_storage_service.dart';
import 'login_screen.dart';

class SettingsScreen extends StatefulWidget {
  final UserModel user;
  const SettingsScreen({super.key, required this.user});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final LocalStorageService _storageService = LocalStorageService();
  Map<String, dynamic> _stats = {'totalProducts': 0, 'totalStock': 0, 'totalValue': 0.0, 'lowStock': 0};

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    final s = await _storageService.getStats(widget.user.uid);
    if (mounted) setState(() => _stats = s);
  }

  void _showAboutDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(children: [
          Icon(Icons.storefront, color: Colors.indigo, size: 28),
          SizedBox(width: 10),
          Text('Sistema de Inventario'),
        ]),
        content: const Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Versión: 1.0.0', style: TextStyle(fontWeight: FontWeight.bold)),
          SizedBox(height: 8),
          Text('Aplicación de gestión de inventario para tiendas de abarrotes y negocios en general.'),
          SizedBox(height: 12),
          Text('Funcionalidades:', style: TextStyle(fontWeight: FontWeight.bold)),
          SizedBox(height: 4),
          Text('• Registro y autenticación local\n• Gestión de productos\n• Categorías personalizadas\n• Reportes e inventario\n• Almacenamiento seguro local'),
        ]),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.indigo, foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cerrar'),
          ),
        ],
      ),
    );
  }

  void _confirmClearData() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(children: [
          Icon(Icons.warning_amber, color: Colors.red),
          SizedBox(width: 8),
          Text('¿Borrar inventario?'),
        ]),
        content: const Text('Se eliminarán TODOS los productos de tu inventario. Esta acción no se puede deshacer.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            onPressed: () async {
              Navigator.pop(ctx);
              final products = await _storageService.getProductsByUser(widget.user.uid);
              for (var p in products) {
                await _storageService.deleteProduct(p.id);
              }
              _loadStats();
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                  content: Text('🗑️ Inventario borrado'),
                  backgroundColor: Colors.orange,
                ));
              }
            },
            child: const Text('Sí, borrar todo'),
          ),
        ],
      ),
    );
  }

  void _confirmLogout() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cerrar sesión'),
        content: const Text('¿Estás seguro que deseas salir?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            onPressed: () async {
              await AuthService().logout();
              if (mounted) {
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                  (route) => false,
                );
              }
            },
            child: const Text('Cerrar sesión'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Configuración'),
        backgroundColor: Colors.indigo.shade100,
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Header perfil
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 30, horizontal: 20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.indigo.shade400, Colors.indigo.shade700],
                  begin: Alignment.topLeft, end: Alignment.bottomRight,
                ),
              ),
              child: Column(children: [
                CircleAvatar(
                  radius: 40,
                  backgroundColor: Colors.white,
                  child: Text(
                    widget.user.username[0].toUpperCase(),
                    style: const TextStyle(fontSize: 36, color: Colors.indigo, fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(height: 12),
                Text(widget.user.username, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                Text(widget.user.email, style: const TextStyle(color: Colors.white70, fontSize: 13)),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(20)),
                  child: Text(widget.user.role.toUpperCase(),
                      style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                ),
              ]),
            ),

            // Stats rápidas
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(children: [
                Expanded(child: _miniStat('${_stats['totalProducts']}', 'Productos', Colors.blue)),
                const SizedBox(width: 8),
                Expanded(child: _miniStat('${_stats['totalStock']}', 'En stock', Colors.teal)),
                const SizedBox(width: 8),
                Expanded(child: _miniStat('\$${(_stats['totalValue'] as double).toStringAsFixed(0)}', 'Valor', Colors.green)),
              ]),
            ),

            // Sección Info
            _sectionHeader('Información'),
            _settingsTile(Icons.storefront, 'Tipo de negocio', 'Tienda de Abarrotes', Colors.orange),
            _settingsTile(Icons.info_outline, 'Acerca de la app', 'Ver detalles', Colors.indigo,
                onTap: _showAboutDialog),

            // Sección Datos
            _sectionHeader('Gestión de Datos'),
            _settingsTile(Icons.delete_sweep, 'Limpiar inventario', 'Eliminar todos los productos', Colors.red,
                onTap: _confirmClearData),

            // Sección Cuenta
            _sectionHeader('Cuenta'),
            _settingsTile(Icons.logout, 'Cerrar sesión', widget.user.email, Colors.red,
                onTap: _confirmLogout, textColor: Colors.red),

            const SizedBox(height: 30),
            const Text('Sistema de Inventario v1.0.0', style: TextStyle(color: Colors.grey, fontSize: 12)),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _miniStat(String value, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(children: [
        Text(value, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: color)),
        Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey)),
      ]),
    );
  }

  Widget _sectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(title.toUpperCase(),
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.grey.shade600, letterSpacing: 1.2)),
      ),
    );
  }

  Widget _settingsTile(IconData icon, String title, String subtitle, Color color,
      {VoidCallback? onTap, Color? textColor}) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      elevation: 1,
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: color.withOpacity(0.12),
          child: Icon(icon, color: color, size: 20),
        ),
        title: Text(title, style: TextStyle(fontWeight: FontWeight.w600, color: textColor)),
        subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
        trailing: onTap != null ? Icon(Icons.chevron_right, color: Colors.grey.shade400) : null,
        onTap: onTap,
      ),
    );
  }
}