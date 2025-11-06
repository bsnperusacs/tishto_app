// lib/paginas/inicio_pagina.dart

import 'package:flutter/material.dart';

class InicioPagina extends StatelessWidget {
  const InicioPagina({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("TISHTO"),
        backgroundColor: Colors.brown[400],
      ),
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            DrawerHeader(
              decoration: BoxDecoration(color: Colors.brown[300]),
              child: const Text(
                "Menú Principal",
                style: TextStyle(color: Colors.white, fontSize: 24),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.inventory),
              title: const Text("Inventario"),
              onTap: () {
                Navigator.pushNamed(context, '/inventario');
              },
            ),
            ListTile(
              leading: const Icon(Icons.assignment),
              title: const Text("Alquileres"),
              onTap: () {
                Navigator.pushNamed(context, '/alquileres');
              },
            ),
            ListTile(
              leading: const Icon(Icons.people),
              title: const Text("Clientes"),
              onTap: () {
                Navigator.pushNamed(context, '/clientes');
              },
            ),
                        ListTile(
              leading: const Icon(Icons.bar_chart),
              title: const Text("Reportes"),
              onTap: () {
                Navigator.pushNamed(context, '/reportes');
              },
            ),
            ListTile(
              leading: const Icon(Icons.shopping_bag),
              title: const Text("Pedidos"),
              onTap: () {
                Navigator.pushNamed(context, '/pedidos');
              },
            ),
            ListTile(
              leading: const Icon(Icons.point_of_sale),
              title: const Text("Caja"),
              onTap: () {
                Navigator.pushNamed(context, '/caja');
              },
            ),
            ListTile(
              leading: const Icon(Icons.bar_chart),
              title: const Text("Reportes"),
              onTap: () {
                Navigator.pushNamed(context, '/reportes');
              },
            ),
          ],
        ),
      ),
      body: const Padding(
        padding: EdgeInsets.all(20.0),
        child: Center(
          child: Text(
            "Confesión y Alquiler de Vestuarios TISHTO\n\n"
            "Respetamos y valoramos la riqueza del folklore peruano. "
            "Cada vestimenta es un símbolo de identidad cultural que "
            "merece ser conservado e innovado con responsabilidad y criterio.",
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 18, fontStyle: FontStyle.italic),
          ),
        ),
      ),
    );
  }
}
