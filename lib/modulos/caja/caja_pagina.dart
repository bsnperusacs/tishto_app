// lib/modulos/caja/caja_pagina.dart
import 'package:flutter/material.dart';

class CajaPagina extends StatelessWidget {
  const CajaPagina({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Caja')),
      body: const Center(child: Text('Caja (pagos, cierre diario)')),
    );
  }
}
