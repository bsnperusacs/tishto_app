import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'agregar_articulo.dart';
import 'articulo_detalle.dart';
import 'widgets/tarjeta_articulo.dart';

class InventarioPagina extends StatefulWidget {
  const InventarioPagina({super.key});

  @override
  State<InventarioPagina> createState() => _InventarioPaginaState();
}

class _InventarioPaginaState extends State<InventarioPagina> {
  final db = FirebaseFirestore.instance;

  String busqueda = "";
  String filtroEstado = "Todos";
  String filtroCategoria = "Todas";

  final estados = ["Todos", "Disponible", "Alquilado", "Vendido"];
  final categorias = ["Todas", "Vestimenta", "Accesorios", "Decoración"];

  // 👇 Controlador para la barra de búsqueda
  final TextEditingController _searchController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Inventario"),
        backgroundColor: Colors.brown[400],
      ),
      body: Column(
        children: [
          // 🔎 Barra de búsqueda
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: TextField(
              controller: _searchController,
              onChanged: (val) => setState(() => busqueda = val.toLowerCase()),
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: "Buscar por nombre...",
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),

          // 📌 Filtro Estado
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4),
            child: DropdownButtonFormField<String>(
              initialValue: filtroEstado,
              decoration: const InputDecoration(
                labelText: "Estado",
                border: OutlineInputBorder(),
              ),
              items: estados
                  .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                  .toList(),
              onChanged: (val) => setState(() => filtroEstado = val ?? "Todos"),
            ),
          ),

          // 📌 Filtro Categoría
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4),
            child: DropdownButtonFormField<String>(
              initialValue: filtroCategoria,
              decoration: const InputDecoration(
                labelText: "Categoría",
                border: OutlineInputBorder(),
              ),
              items: categorias
                  .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                  .toList(),
              onChanged: (val) =>
                  setState(() => filtroCategoria = val ?? "Todas"),
            ),
          ),

          // 🧹 Botón limpiar filtros
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () {
                setState(() {
                  busqueda = "";
                  filtroEstado = "Todos";
                  filtroCategoria = "Todas";
                  _searchController.clear(); // 👈 limpiar también el campo
                });
              },
              icon: const Icon(Icons.clear),
              label: const Text("Limpiar"),
            ),
          ),

          // 📋 Lista de artículos
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: db.collection("inventario").snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text("Aún no tienes artículos en el inventario"),
                        const SizedBox(height: 20),
                        ElevatedButton.icon(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => const AgregarArticulo()),
                            );
                          },
                          icon: const Icon(Icons.add),
                          label: const Text("Agregar Artículo"),
                        )
                      ],
                    ),
                  );
                }

                // Aplicar filtros
                var docs = snapshot.data!.docs.where((doc) {
                  final nombre =
                      (doc["nombre"] ?? "").toString().toLowerCase();
                  final estado = (doc["estado"] ?? "").toString();
                  final categoria = (doc["categoria"] ?? "").toString();

                  final coincideBusqueda = nombre.contains(busqueda);
                  final coincideEstado =
                      filtroEstado == "Todos" || estado == filtroEstado;
                  final coincideCategoria = filtroCategoria == "Todas" ||
                      categoria == filtroCategoria;

                  return coincideBusqueda &&
                      coincideEstado &&
                      coincideCategoria;
                }).toList();

                if (docs.isEmpty) {
                  return const Center(
                    child: Text("No hay resultados con los filtros aplicados"),
                  );
                }

                return ListView.builder(
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final articulo = docs[index];
                    return TarjetaArticulo(
                      data: articulo,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ArticuloDetalle(
                              articuloId: articulo.id,
                              data: articulo,
                            ),
                          ),
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),

      // ➕ Botón flotante
      floatingActionButton: StreamBuilder<QuerySnapshot>(
        stream: db.collection("inventario").snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasData && snapshot.data!.docs.isNotEmpty) {
            return FloatingActionButton(
              backgroundColor: Colors.brown[400],
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AgregarArticulo()),
                );
              },
              child: const Icon(Icons.add),
            );
          }
          return const SizedBox.shrink();
        },
      ),
    );
  }
}
