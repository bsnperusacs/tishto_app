// lib/modulos/reportes/reportes_pagina.dart
import 'package:flutter/material.dart';

class ReportesPagina extends StatelessWidget {
  const ReportesPagina({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Reportes')),
      body: const Center(child: Text('Reportes (ocupación, ventas, morosidad)')),
    );
  }
}
