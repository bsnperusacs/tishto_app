// lib/modulos/inventario/articulo_detalle.dart

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'editar_articulo.dart';
import 'stock_inventario.dart';

class ArticuloDetalle extends StatelessWidget {
  final String articuloId;
  final DocumentSnapshot data;

  const ArticuloDetalle({
    super.key,
    required this.articuloId,
    required this.data,
  });

  @override
  Widget build(BuildContext context) {
    final articulo = data.data() as Map<String, dynamic>;

    return Scaffold(
      appBar: AppBar(
        title: Text(articulo["nombre"] ?? "Detalle"),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => EditarArticulo(
                    articuloId: articuloId,
                    data: articulo,
                  ),
                ),
              );
            },
          )
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (articulo["imagen_url"] != null)
              Center(
                child: Image.network(
                  articulo["imagen_url"],
                  height: 200,
                  fit: BoxFit.cover,
                ),
              ),
            const SizedBox(height: 20),
            Text("Nombre: ${articulo["nombre"]}", style: const TextStyle(fontSize: 18)),
            Text("Categoría: ${articulo["categoria"] ?? "-"}"),
            Text("Subcategoría: ${articulo["subcategoria"] ?? "-"}"),
            Text("Talla: ${articulo["talla"] ?? "-"}"),
            Text("Condición: ${articulo["condicion"] ?? "-"}"),
            Text("Estado: ${articulo["estado"] ?? "-"}"),
            const Divider(),
            Text("💲 Precio costo: S/. ${articulo["precio_costo"] ?? 0}"),
            Text("💲 Precio alquiler: S/. ${articulo["precio_alquiler"] ?? 0}"),
            Text("💲 Precio venta: S/. ${articulo["precio_venta"] ?? 0}"),
            const Divider(),
            Text("📦 Stock: ${articulo["stock"] ?? 0}"),
            const Divider(),
            Text("Detalles: ${articulo["detalles"] ?? ""}"),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              icon: const Icon(Icons.move_up),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => StockInventario(
                      articuloId: articuloId,
                      stockActual: articulo["stock"] ?? 0,
                    ),
                  ),
                );
              },
              label: const Text("Registrar movimiento de stock"),
            ),
          ],
        ),
      ),
    );
  }
}
