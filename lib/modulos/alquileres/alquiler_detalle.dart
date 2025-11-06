// lib/modulos/alquileres/alquiler_detalle.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'editar_alquiler.dart';
import 'penalizacion_alquiler.dart';

class AlquilerDetallePage extends StatelessWidget {
  final String alquilerId;
  final bool isAdmin;
  const AlquilerDetallePage({
    super.key,
    required this.alquilerId,
    this.isAdmin = false,
  });

  String _formatDate(dynamic ts) {
    if (ts == null) return '—';
    if (ts is Timestamp) {
      return DateFormat("dd/MM/yyyy").format(ts.toDate());
    }
    return ts.toString();
  }

  /// Procesa devolución normal (sin cobros extra)
  Future<void> _procesarDevolucion(
      BuildContext context, bool esAtraso) async {
    final alquilerRef =
        FirebaseFirestore.instance.collection('alquileres').doc(alquilerId);

    try {
      await FirebaseFirestore.instance.runTransaction((tx) async {
        final alqSnap = await tx.get(alquilerRef);
        if (!alqSnap.exists) throw Exception('Alquiler no encontrado');

        final data = alqSnap.data() ?? {};
        final articulos =
            List<Map<String, dynamic>>.from(data['articulos'] ?? []);

        final inventarios = <DocumentReference, Map<String, dynamic>>{};
        for (var art in articulos) {
          final ref = art['ref'] as DocumentReference?;
          if (ref == null) continue;
          final invSnap = await tx.get(ref);
          inventarios[ref] =
              (invSnap.data() as Map<String, dynamic>? ?? {});
        }

        for (var art in articulos) {
          final ref = art['ref'] as DocumentReference?;
          if (ref == null) continue;
          final cant = (art['cantidad'] ?? 0) as int;
          final invData = inventarios[ref] ?? {};
          final stockActual = (invData['stock'] ?? 0);
          final int stockInt = stockActual is int
              ? stockActual
              : (stockActual is num ? stockActual.toInt() : 0);

          tx.update(ref, {
            'stock': stockInt + cant,
            'estado': 'Disponible',
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }

        tx.update(alquilerRef, {
          'estado': esAtraso ? 'Devuelto con atraso' : 'Devuelto a tiempo',
          'fechaDevolucionReal': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      });

      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(esAtraso
                ? "Alquiler devuelto con atraso"
                : "Alquiler devuelto a tiempo")),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error: $e")),
      );
    }
  }

  /// Pregunta conformidad y maneja atrasos
  Future<void> _marcarComoDevuelto(BuildContext context) async {
    final alquilerRef =
        FirebaseFirestore.instance.collection('alquileres').doc(alquilerId);

    final alqSnap = await alquilerRef.get();
    final data = alqSnap.data() ?? {};
    final fechaDevolucion = data['fechaDevolucion'] as Timestamp?;
    final bool esAtraso =
        fechaDevolucion != null && DateTime.now().isAfter(fechaDevolucion.toDate());

    // Popup principal
    final conforme = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("¿Confirmar devolución?"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FilledButton.icon(
              onPressed: () => Navigator.of(ctx).pop(true),
              icon: const Icon(Icons.check_circle),
              label: const Text("Sí, devolver"),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => Navigator.of(ctx).pop(false),
              icon: const Icon(Icons.close),
              label: const Text("No, revisar"),
            ),
          ],
        ),
      ),
    );

    // Caso conforme
    if (conforme == true) {
      if (esAtraso) {
        // Popup extra atraso
        final cobrar = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text("Devolución fuera de fecha"),
            content: Text(
              "Este cliente está entregando fuera de fecha.\n¿Deseas generar un cobro extra por retraso?",
              style: Theme.of(ctx).textTheme.bodyMedium!.copyWith(
                fontSize: 15,
                color: Theme.of(ctx).colorScheme.onSurface,
              ),
            ),
            actions: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FilledButton.icon(
                    onPressed: () => Navigator.of(ctx).pop(true),
                    icon: const Icon(Icons.attach_money),
                    label: const Text("Sí, generar cobro"),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () => Navigator.of(ctx).pop(false),
                    icon: const Icon(Icons.close),
                    label: const Text("No, solo registrar"),
                  ),
                ],
              )
            ],
          ),
        );
        if (cobrar == true) {
          if (!context.mounted) return;
          Navigator.of(context).push(MaterialPageRoute(
            builder: (_) => PenalizacionAlquilerPage(
              alquilerId: alquilerId,
              opciones: const ["retraso"], // manda a penalización por atraso
            ),
          ));
          return;
        } else {
          await _procesarDevolucion(context, true);
          return;
        }
      } else {
        await _procesarDevolucion(context, false);
        return;
      }
    }

    // Caso no conforme → penalización daños/pérdidas
    if (conforme == false) {
      if (!context.mounted) return;
      
      final opciones = <String>{};   // ✅ define aquí, antes del StatefulBuilder

      await showDialog(
        context: context,
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, setState) {
            return AlertDialog(
              title: const Text("Observaciones"),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                CheckboxListTile(
                  title: const Text("Pérdida / Daño total"),
                  value: opciones.contains("perdida"),
                  onChanged: (v) => setState(() {
                    if (v == true) {
                      opciones.add("perdida");
                    } else {
                      opciones.remove("perdida");
                    }
                  }),
                ),
                CheckboxListTile(
                  title: const Text("Daño con reparación"),
                  value: opciones.contains("reparacion"),
                  onChanged: (v) => setState(() {
                    if (v == true) {
                      opciones.add("reparacion");
                    } else {
                      opciones.remove("reparacion");
                    }
                  }),
                ),


                ],
              ),
              actions: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FilledButton.icon(
                      onPressed: () {
                        Navigator.of(ctx).pop();
                        if (context.mounted) {
                          Navigator.of(context).push(MaterialPageRoute(
                            builder: (_) => PenalizacionAlquilerPage(
                              alquilerId: alquilerId,
                              opciones: opciones.toList(),
                            ),
                          ));
                        }
                      },
                      icon: const Icon(Icons.arrow_forward),
                      label: const Text("Continuar"),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: () => Navigator.of(ctx).pop(),
                      icon: const Icon(Icons.close),
                      label: const Text("Cancelar"),
                    ),
                  ],
                )
              ],
            );
          },
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Detalle del alquiler"),
        actions: [
          StreamBuilder<DocumentSnapshot>(
            stream: FirebaseFirestore.instance
                .collection('alquileres')
                .doc(alquilerId)
                .snapshots(),
            builder: (context, snapshot) {
              if (!snapshot.hasData) return const SizedBox.shrink();
              final data = snapshot.data!.data() as Map<String, dynamic>?;
              if (data == null) return const SizedBox.shrink();

              final estado = data['estado'] ?? '';
              final puedeEditar = isAdmin ||
                  (estado != 'Devuelto a tiempo' &&
                      estado != 'Devuelto con atraso' &&
                      estado != 'Penalizado');

              return Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.edit),
                    onPressed: puedeEditar
                        ? () {
                            Navigator.of(context).push(MaterialPageRoute(
                              builder: (_) =>
                                  EditarAlquilerPage(alquilerId: alquilerId),
                            ));
                          }
                        : null,
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete),
                    onPressed: isAdmin
                        ? () async {
                            final confirmar = await showDialog<bool>(
                              context: context,
                              builder: (ctx) => AlertDialog(
                                title: const Text("Eliminar alquiler"),
                                content: const Text(
                                    "¿Seguro que deseas eliminar este alquiler?"),
                                actions: [
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      FilledButton.icon(
                                        onPressed: () =>
                                            Navigator.of(ctx).pop(true),
                                        icon: const Icon(Icons.delete),
                                        label: const Text("Eliminar"),
                                      ),
                                      const SizedBox(height: 12),
                                      OutlinedButton.icon(
                                        onPressed: () =>
                                            Navigator.of(ctx).pop(false),
                                        icon: const Icon(Icons.close),
                                        label: const Text("Cancelar"),
                                      ),
                                    ],
                                  )
                                ],
                              ),
                            );
                            if (confirmar == true) {
                              await FirebaseFirestore.instance
                                  .collection('alquileres')
                                  .doc(alquilerId)
                                  .delete();
                            }
                          }
                        : null,
                  ),
                ],
              );
            },
          )
        ],
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance
            .collection('alquileres')
            .doc(alquilerId)
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final data = snapshot.data!.data() as Map<String, dynamic>?;

          if (data == null) {
            return const Center(child: Text("Alquiler no encontrado"));
          }

          final articulos =
              List<Map<String, dynamic>>.from(data['articulos'] ?? []);

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text("Cliente: ${data['cliente'] ?? ''}"),
              Text("Estado: ${data['estado'] ?? ''}"),
              const SizedBox(height: 8),
              Text("Subtotal: S/. ${data['subtotal'] ?? 0}"),
              Text("Descuento: S/. ${data['descuento'] ?? 0}"),
              if ((data['penalizacion'] ?? {})['retraso'] != null &&
                  (data['penalizacion']['retraso'] ?? 0) > 0)
                Text("Penalización por atraso: S/. ${(data['penalizacion']['retraso'] as num).toStringAsFixed(2)}"),
              Text(
                "Total a pagar: S/. ${data['precioTotal'] ?? 0}",
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text("Fecha inicio: ${_formatDate(data['fechaInicio'])}"),
              Text(
                  "Fecha devolución pactada: ${_formatDate(data['fechaDevolucion'])}"),
              if (data['fechaDevolucionReal'] != null)
                Text(
                    "Fecha devolución real: ${_formatDate(data['fechaDevolucionReal'])}"),
              Text("Notas: ${data['notas'] ?? ''}"),
              const Divider(),
              const Text("Artículos:"),
              const SizedBox(height: 8),
              Column(
                children: articulos.map((a) {
                  return Card(
                    child: ListTile(
                      title: Text(
                        a['nombre'],
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                      subtitle: Text(
                        "Cantidad: ${a['cantidad']} • Unit: S/. ${a['precioUnitario']}",
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: Text(
                        "S/. ${(a['precioUnitario'] * a['cantidad']).toStringAsFixed(2)}",
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 24),
              if ((data['estado'] ?? '') != 'Devuelto a tiempo' &&
                  (data['estado'] ?? '') != 'Devuelto con atraso' &&
                  (data['estado'] ?? '') != 'Penalizado')
                FilledButton.icon(
                  onPressed: () => _marcarComoDevuelto(context),
                  icon: const Icon(Icons.assignment_turned_in),
                  label: const Text("Marcar como devuelto"),
                ),
            ],
          );
        },
      ),
    );
  }
}
