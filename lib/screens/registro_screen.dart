import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import '../services/auth_service.dart';
import '../widgets/custom_button.dart';
import 'login_screen.dart';

class RegistroScreen extends StatefulWidget {
  const RegistroScreen({super.key});

  @override
  State<RegistroScreen> createState() => _RegistroScreenState();
}

class _RegistroScreenState extends State<RegistroScreen> {
  bool _aceptoPrivacidad = false;
  bool _isLoading = false;

  final _formKey = GlobalKey<FormState>();
  final _usuarioController = TextEditingController();
  final _correoController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final AuthService _authService = AuthService();

  void _mostrarAvisoPrivacidad() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.privacy_tip, color: Colors.indigo),
            SizedBox(width: 10),
            Text("Aviso de Privacidad"),
          ],
        ),
        content: const SingleChildScrollView(
          child: Text(
            "AVISO Y CONSENTIMIENTO DE USO DE DATOS PERSONALES:\n\n"
            "En cumplimiento con la normativa vigente, se le informa que los datos "
            "recabados en este formulario (nombre, correo y contraseña) serán "
            "tratados con la única finalidad de gestionar su acceso a la plataforma.\n\n"
            "Al marcar la casilla de aceptación, usted otorga su consentimiento "
            "expreso e informado para que estos datos sean almacenados de forma "
            "segura y utilizados exclusivamente para fines académicos y de seguridad "
            "dentro de esta aplicación de gestión de inventarios.",
            textAlign: TextAlign.justify,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("ENTENDIDO Y CERRAR", style: TextStyle(color: Colors.indigo)),
          ),
        ],
      ),
    );
  }

  Future<void> _registrar() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_aceptoPrivacidad) {
      Fluttertoast.showToast(msg: "Debes aceptar el aviso de privacidad");
      return;
    }

    setState(() => _isLoading = true);

    try {
      await _authService.registerWithConsent(
        username: _usuarioController.text.trim(),
        email: _correoController.text.trim(),
        password: _passwordController.text,
        privacyAccepted: _aceptoPrivacidad,
      );

      if (mounted) {
        Fluttertoast.showToast(msg: "✅ Registro exitoso. Ahora inicia sesión.");
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const LoginScreen()),
        );
      }
    } catch (e) {
      if (mounted) {
        String mensaje = "❌ Error: ";
        if (e.toString().contains('email-already-in-use')) {
          mensaje += "El correo ya está registrado";
        } else if (e.toString().contains('weak-password')) {
          mensaje += "La contraseña es muy débil (mínimo 6 caracteres)";
        } else {
          mensaje += e.toString();
        }
        Fluttertoast.showToast(msg: mensaje);
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Registro de Nuevo Usuario"),
        backgroundColor: Colors.indigo.shade100,
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(25.0),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              const Icon(Icons.storefront, size: 80, color: Colors.indigo),
              const SizedBox(height: 10),
              const Text(
                "Sistema de Inventario",
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.indigo),
              ),
              const SizedBox(height: 25),

              TextFormField(
                controller: _usuarioController,
                decoration: const InputDecoration(
                  labelText: "Nombre de Usuario",
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.person),
                ),
                validator: (v) => v == null || v.isEmpty ? "Campo requerido" : null,
              ),
              const SizedBox(height: 15),

              TextFormField(
                controller: _correoController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: "Correo Electrónico",
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.email),
                ),
                validator: (v) {
                  if (v == null || v.isEmpty) return "Campo requerido";
                  if (!v.contains('@')) return "Correo inválido";
                  return null;
                },
              ),
              const SizedBox(height: 15),

              TextFormField(
                controller: _passwordController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: "Contraseña",
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.lock),
                ),
                validator: (v) => v == null || v.length < 6 ? "Mínimo 6 caracteres" : null,
              ),
              const SizedBox(height: 15),

              TextFormField(
                controller: _confirmPasswordController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: "Confirmar Contraseña",
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.lock_outline),
                ),
                validator: (v) {
                  if (v == null || v.isEmpty) return "Campo requerido";
                  if (v != _passwordController.text) return "Las contraseñas no coinciden";
                  return null;
                },
              ),
              const SizedBox(height: 20),

              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.indigo.shade100),
                ),
                child: Row(
                  children: [
                    Checkbox(
                      value: _aceptoPrivacidad,
                      onChanged: (bool? value) {
                        setState(() => _aceptoPrivacidad = value ?? false);
                      },
                      activeColor: Colors.indigo,
                    ),
                    Expanded(
                      child: GestureDetector(
                        onTap: _mostrarAvisoPrivacidad,
                        child: const Text(
                          "Acepto el Aviso de Privacidad y el uso de mis datos personales (Leer aviso)",
                          style: TextStyle(fontSize: 13, color: Colors.indigo, decoration: TextDecoration.underline),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 30),

              CustomButton(
                text: "REGISTRARSE",
                onPressed: _registrar,
                isLoading: _isLoading,
              ),

              const SizedBox(height: 20),

              TextButton(
                onPressed: () => Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (context) => const LoginScreen()),
                ),
                child: const Text("¿Ya tienes cuenta? Inicia sesión"),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _usuarioController.dispose();
    _correoController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }
}
