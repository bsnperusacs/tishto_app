import 'package:flutter/material.dart';
import 'auth_servicio.dart';
import 'package:firebase_auth/firebase_auth.dart';

class LoginPagina extends StatelessWidget {
  final AuthServicio _authServicio = AuthServicio(); // ahora sí existe

  LoginPagina({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Login")),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ElevatedButton.icon(
              icon: const Icon(Icons.facebook, color: Colors.white),
              label: const Text("Iniciar con Facebook"),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blueAccent,
                foregroundColor: Colors.white,
              ),
              onPressed: () async {
                final userCred = await _authServicio.signInWithFacebook();
                _showResult(context, userCred);
              },
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              icon: const Icon(Icons.g_mobiledata, color: Colors.white),
              label: const Text("Iniciar con Google"),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.redAccent,
                foregroundColor: Colors.white,
              ),
              onPressed: () async {
                final userCred = await _authServicio.signInWithGoogle();
                _showResult(context, userCred);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showResult(BuildContext context, UserCredential? userCred) {
    if (userCred != null) {
      final user = userCred.user;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("✅ Bienvenido ${user?.displayName ?? "usuario"}")),
      );

      Navigator.pushReplacementNamed(context, '/inicio');
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("❌ Falló el login")),
      );
    }
  }
}
