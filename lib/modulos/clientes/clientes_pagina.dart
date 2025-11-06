// lib/modulos/clientes/clientes_pagina.dart
import 'package:flutter/material.dart';

class ClientesPagina extends StatelessWidget {
  const ClientesPagina({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Clientes')),
      body: const Center(child: Text('Clientes (pendiente CRUD)')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {},
        icon: const Icon(Icons.person_add_alt_1_outlined),
        label: const Text('Nuevo'),
      ),
    );
  }
}
