import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';

class AuthService {
  static const String _usersKey = 'registered_users';
  static const String _currentUserKey = 'current_user';

  // Obtener todos los usuarios registrados
  Future<List<Map<String, dynamic>>> _getUsers() async {
    final prefs = await SharedPreferences.getInstance();
    final String? data = prefs.getString(_usersKey);
    if (data == null) return [];
    final List<dynamic> list = jsonDecode(data);
    return list.cast<Map<String, dynamic>>();
  }

  // Guardar lista de usuarios
  Future<void> _saveUsers(List<Map<String, dynamic>> users) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_usersKey, jsonEncode(users));
  }

  // Registro con consentimiento
  Future<UserModel?> registerWithConsent({
    required String username,
    required String email,
    required String password,
    required bool privacyAccepted,
  }) async {
    if (!privacyAccepted) throw Exception('Debes aceptar el aviso de privacidad');

    final users = await _getUsers();

    // Verificar si el correo ya está registrado
    final exists = users.any((u) => u['email'] == email.toLowerCase().trim());
    if (exists) throw Exception('email-already-in-use');

    // Validar contraseña
    if (password.length < 6) throw Exception('weak-password');

    final uid = DateTime.now().millisecondsSinceEpoch.toString();
    final newUser = UserModel(
      uid: uid,
      username: username,
      email: email.toLowerCase().trim(),
      role: 'admin',
      createdAt: DateTime.now(),
    );

    // Guardar usuario con password (solo localmente)
    final userMap = newUser.toMap();
    userMap['password'] = password;
    users.add(userMap);
    await _saveUsers(users);

    return newUser;
  }

  // Login
  Future<UserModel?> login(String email, String password) async {
    final users = await _getUsers();

    final userData = users.firstWhere(
      (u) =>
          u['email'] == email.toLowerCase().trim() &&
          u['password'] == password,
      orElse: () => {},
    );

    if (userData.isEmpty) {
      throw Exception('user-not-found');
    }

    final userModel = UserModel.fromMap(userData);

    // Guardar sesión actual
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_currentUserKey, jsonEncode(userModel.toMap()));

    return userModel;
  }

  // Cerrar sesión
  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_currentUserKey);
  }

  // Obtener usuario actual (si hay sesión activa)
  Future<UserModel?> getCurrentUser() async {
    final prefs = await SharedPreferences.getInstance();
    final String? data = prefs.getString(_currentUserKey);
    if (data == null) return null;
    return UserModel.fromMap(jsonDecode(data));
  }
}
