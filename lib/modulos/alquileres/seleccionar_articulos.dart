// lib/modulos/alquileres/seleccionar_articulos.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class SeleccionarArticulosPage extends StatefulWidget {
  const SeleccionarArticulosPage({super.key});

  @override
  State<SeleccionarArticulosPage> createState() => _SeleccionarArticulosPageState();
}

class _SeleccionarArticulosPageState extends State<SeleccionarArticulosPage> {
  final TextEditingController _busquedaCtrl = TextEditingController();
  final List<Map<String, dynamic>> _seleccionados = [];

  @override
  void dispose() {
    _busquedaCtrl.dispose();
    super.dispose();
  }

  Future<int?> _pedirCantidad(BuildContext context, int maxStock) async {
    final ctrl = TextEditingController();
    return await showDialog<int>(
      context: context,
      builder: (_) {
        return AlertDialog(
          title: const Text("Cantidad a alquilar"),
          content: TextField(
            controller: ctrl,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              hintText: "Máximo $maxStock",
              border: const OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancelar")),
            FilledButton(
  onPressed: () async {
    final n = int.tryParse(ctrl.text);

    if (n == null || n <= 0) return;

    if (n > maxStock) {
      // Mostrar alerta de stock insuficiente
      final respuesta = await showDialog<bool>(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text("Stock no disponible"),
          content: const Text(
              "La cantidad solicitada excede el stock disponible.\n\n¿Desea generar un pedido de confección?"),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text("No"),
            ),
                          FilledButton(
                            onPressed: () => Navigator.pop(context, true),
                            child: const Text("Sí"),
                          ),
                        ],
                      ),
                    );

                    if (respuesta == true && context.mounted) {
                      Navigator.pop(context); // cerrar el diálogo de cantidad
                      Navigator.pushNamed(context, '/pedidos'); // ir a página pedidos
                    }
                    return;
                  }

                  Navigator.pop(context, n); // cantidad válida
                },
                child: const Text("Aceptar"),
              ),

          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final ref = FirebaseFirestore.instance
        .collection('inventario')
        .where('estado', isEqualTo: 'Disponible')
        .orderBy('nombre');

    return Scaffold(
      appBar: AppBar(title: const Text('Seleccionar artículos')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8),
            child: TextField(
              controller: _busquedaCtrl,
              decoration: const InputDecoration(
                hintText: 'Buscar artículo...',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: ref.snapshots(),
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snap.hasError) {
                  return Center(child: Text('Error: ${snap.error}'));
                }
                final items = snap.data?.docs ?? [];
                final query = _busquedaCtrl.text.trim().toLowerCase();
                final filtrados = query.isEmpty
                    ? items
                    : items.where((d) {
                        final nombre = (d.data()['nombre'] ?? '').toString().toLowerCase();
                        return nombre.contains(query);
                      }).toList();

                if (filtrados.isEmpty) {
                  return const Center(child: Text('No hay artículos disponibles'));
                }

                return ListView.builder(
                  itemCount: filtrados.length,
                  itemBuilder: (_, i) {
                    final d = filtrados[i];
                    final data = d.data();
                    final nombre = (data['nombre'] ?? '—').toString();
                    final stock = (data['stock'] ?? 0) as int;
                    final precio = (data['precio_alquiler'] ?? 0).toDouble();
                    final imagenUrl = (data['imagen_url'] ?? '').toString();

                    return ListTile(
                      leading: imagenUrl.isNotEmpty
                          ? Image.network(imagenUrl, width: 40, height: 40, fit: BoxFit.cover)
                          : const Icon(Icons.image_not_supported),
                      title: Text(nombre),
                      subtitle: Text("Stock: $stock • S/. $precio"),
                      trailing: const Icon(Icons.add_circle_outline),
                      onTap: () async {
                        final cant = await _pedirCantidad(context, stock);
                        if (cant == null) return;
                        setState(() {
                          final idx = _seleccionados.indexWhere((e) => e['ref'] == d.reference);
                          if (idx >= 0) {
                            _seleccionados[idx]['cantidad'] += cant;
                          } else {
                            _seleccionados.add({
                              'ref': d.reference,
                              'nombre': nombre,
                              'precioUnitario': precio,
                              'stock': stock,
                              'imagenUrl': imagenUrl,
                              'cantidad': cant,
                            });
                          }
                        });
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        color: Colors.brown[50],
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_seleccionados.isNotEmpty)
              Column(
                children: [
                  ..._seleccionados.map((a) {
                    return ListTile(
                      leading: a['imagenUrl'] != null && a['imagenUrl'].toString().isNotEmpty
                          ? Image.network(a['imagenUrl'], width: 40, height: 40, fit: BoxFit.cover)
                          : const Icon(Icons.image),
                      title: Text("${a['nombre']} x${a['cantidad']}"),
                      subtitle: Text("S/. ${a['precioUnitario']} c/u"),
                      trailing: Text(
                        "S/. ${(a['precioUnitario'] * a['cantidad']).toStringAsFixed(2)}",
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    );
                  }),
                  const Divider(),
                  Align(
                    alignment: Alignment.centerRight,
                    child: Text(
                      "TOTAL: S/. ${_seleccionados.fold(0.0, (t, a) => t + (a['precioUnitario'] * a['cantidad']))}",
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text("Cancelar"),
                ),
                FilledButton.icon(
                  onPressed: _seleccionados.isEmpty
                      ? null
                      : () => Navigator.pop(context, _seleccionados),
                  icon: const Icon(Icons.check),
                  label: const Text("Aceptar selección"),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
