// lib/aplicacion/aplicacion.dart
import 'package:flutter/material.dart';
import 'rutas.dart';
import 'tema.dart';

class Aplicacion extends StatelessWidget {
  const Aplicacion({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TISHTO',
      debugShowCheckedModeBanner: false,
      theme: construirTema(),
      initialRoute: '/',
      routes: construirRutas(),
    );
  }
}
