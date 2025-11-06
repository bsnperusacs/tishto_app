// lib/aplicacion/tema.dart
import 'package:flutter/material.dart';

ThemeData construirTema() {
  final esquema = ColorScheme.fromSeed(seedColor: const Color(0xFF8C3D0D));
  return ThemeData(
    colorScheme: esquema,
    useMaterial3: true,
    appBarTheme: const AppBarTheme(centerTitle: true),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 48)),
    ),
  );
}
