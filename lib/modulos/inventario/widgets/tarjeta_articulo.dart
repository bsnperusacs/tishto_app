// lib/modulos/inventario/widgets/tarjeta_articulo.dart

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class TarjetaArticulo extends StatelessWidget {
  final DocumentSnapshot data;
  final VoidCallback? onTap;

  const TarjetaArticulo({
    super.key,
    required this.data,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final articulo = data.data() as Map<String, dynamic>;

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
      child: ListTile(
        onTap: onTap,
        leading: articulo["imagen_url"] != null
            ? Image.network(
                articulo["imagen_url"],
                width: 60,
                height: 60,
                fit: BoxFit.cover,
              )
            : const Icon(Icons.inventory, size: 40),
        title: Text(articulo["nombre"] ?? "Sin nombre"),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("Costo: S/. ${articulo["precio_costo"] ?? 0}"),
            Text("Alquiler: S/. ${articulo["precio_alquiler"] ?? 0}"),
            Text("Stock: ${articulo["stock"] ?? 0}"),
          ],
        ),
        trailing: const Icon(Icons.chevron_right),
      ),
    );
  }
}
