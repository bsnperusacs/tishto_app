import 'package:flutter/material.dart';
import 'usuario_repositorio.dart';

class PerfilConfigurarPagina extends StatefulWidget {
  const PerfilConfigurarPagina({super.key});

  @override
  State<PerfilConfigurarPagina> createState() => _PerfilConfigurarPaginaState();
}

class _PerfilConfigurarPaginaState extends State<PerfilConfigurarPagina> {
  final _nombreCtrl = TextEditingController();
  final _telefonoCtrl = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Configurar perfil")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(controller: _nombreCtrl, decoration: const InputDecoration(labelText: "Nombre")),
            TextField(controller: _telefonoCtrl, decoration: const InputDecoration(labelText: "Teléfono")),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () async {
                await UsuarioRepositorio().guardarUsuario(
                  nombre: _nombreCtrl.text.trim(),
                  telefono: _telefonoCtrl.text.trim(),
                );
                if (mounted) Navigator.pop(context);
              },
              child: const Text("Guardar"),
            )
          ],
        ),
      ),
    );
  }
}
