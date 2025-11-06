// lib/modulos/alquileres/penalizacion_alquiler.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class PenalizacionAlquilerPage extends StatefulWidget {
  final String alquilerId;
  final List<String> opciones;

  const PenalizacionAlquilerPage({
    super.key,
    required this.alquilerId,
    required this.opciones,
  });

  @override
  State<PenalizacionAlquilerPage> createState() =>
      _PenalizacionAlquilerPageState();
}

class _PenalizacionAlquilerPageState extends State<PenalizacionAlquilerPage> {
  bool _cargando = true;

  List<Map<String, dynamic>> _articulos = [];

  final _montoRetrasoCtrl = TextEditingController();
  final _descuentoCtrl = TextEditingController();
 // ✅ NUEVO: modo “sólo atraso” si viniste desde el popup de atraso
      bool get _soloAtraso =>
      widget.opciones.length == 1 && widget.opciones.contains('retraso');

  final Map<String, int> _perdidaTotal = {};
  final Map<String, int> _reparacion = {};

  double _subtotal = 0;
  double _total = 0;

  DateTime? _fechaDevolucionEsperada;

  int _asInt(dynamic v) {
    if (v == null) return 0;
    if (v is int) return v;
    if (v is double) return v.toInt();
    if (v is num) return v.toInt();
    if (v is String) return int.tryParse(v) ?? 0;
    return 0;
  }

  double _asDouble(dynamic v) {
    if (v == null) return 0.0;
    if (v is double) return v;
    if (v is int) return v.toDouble();
    if (v is num) return v.toDouble();
    if (v is String) return double.tryParse(v.replaceAll(',', '.')) ?? 0.0;
    return 0.0;
  }

  DocumentReference<Map<String, dynamic>>? _safeDocRef(dynamic anyRef) {
    if (anyRef is DocumentReference) {
      return anyRef.withConverter<Map<String, dynamic>>(
        fromFirestore: (s, _) => s.data() ?? <String, dynamic>{},
        toFirestore: (v, _) => v,
      );
    }
    if (anyRef is String && anyRef.isNotEmpty) {
      return FirebaseFirestore.instance
          .doc(anyRef)
          .withConverter<Map<String, dynamic>>(
            fromFirestore: (s, _) => s.data() ?? <String, dynamic>{},
            toFirestore: (v, _) => v,
          );
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _cargarArticulos();
    });
  }

  Future<void> _cargarArticulos() async {
    try {
      final alqDoc = await FirebaseFirestore.instance
          .collection('alquileres')
          .doc(widget.alquilerId)
          .get();

      final alqData = alqDoc.data();
      if (alqData == null) {
        if (!mounted) return;
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("No se encontró el alquiler.")),
        );
        return;
      }

      final ts = alqData['fechaDevolucion'];
      if (ts is Timestamp) _fechaDevolucionEsperada = ts.toDate();

      final base = List.from(alqData['articulos'] ?? const []);

      final futures = base.map<Future<Map<String, dynamic>>>((raw) async {
        final art = Map<String, dynamic>.from(raw as Map);
        final ref = _safeDocRef(art['ref']);
        double precioVenta = 0.0;
        try {
          if (ref != null) {
            final snap = await ref.get();
            final inv = snap.data();
            precioVenta = _asDouble(inv?['precio_venta']);
          }
        } catch (_) {}
        art['precio_venta'] = precioVenta;
        return art;
      }).toList();

      final enriched = await Future.wait(futures);

      if (!mounted) return;
      setState(() {
        _articulos = enriched;
      });
      _recalcular();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error cargando artículos: $e")),
      );
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  bool get _esAtraso {
    if (_fechaDevolucionEsperada == null) return false;
    return DateTime.now().isAfter(_fechaDevolucionEsperada!);
  }

  void _recalcular() {
    double subtotal = 0;

    for (var art in _articulos) {
      final String nombre = (art['nombre'] ?? '').toString();
      final double precioVenta = _asDouble(art['precio_venta']);

      final int perd = _perdidaTotal[nombre] ?? 0;
      final int rep = _reparacion[nombre] ?? 0;

      subtotal += perd * precioVenta;
      subtotal += rep * (precioVenta * 0.5);
    }

    final double atraso = _asDouble(_montoRetrasoCtrl.text);
    subtotal += atraso;

    final descuento = _asDouble(_descuentoCtrl.text);

    setState(() {
      _subtotal = subtotal;
      _total = subtotal - descuento;
    });
  }

  Future<void> _guardarPenalizacion() async {
    try {
      final alquilerRef = FirebaseFirestore.instance
          .collection('alquileres')
          .doc(widget.alquilerId);

      await FirebaseFirestore.instance.runTransaction((tx) async {
        final alqSnap = await tx.get(alquilerRef);
        if (!alqSnap.exists) throw Exception("Alquiler no encontrado");
        final alqData = alqSnap.data();

        final Map<String, Map<String, dynamic>> invByPath = {};
        final Set<String> paths = {};
        for (var art in _articulos) {
          final ref = _safeDocRef(art['ref']);
          if (ref == null) continue;
          paths.add(ref.path);
        }
        for (final path in paths) {
          final ref = FirebaseFirestore.instance.doc(path);
          final invSnap = await tx.get(ref);
          invByPath[path] = invSnap.data() ?? <String, dynamic>{};
        }

        final List<Map<String, dynamic>> penalizacionItems = [];

        for (var art in _articulos) {
          final ref = _safeDocRef(art['ref']);
          if (ref == null) continue;

          final String path = ref.path;
          final String nombre = (art['nombre'] ?? '').toString();
          final int cantAlquilada = _asInt(art['cantidad']);
          final invData = invByPath[path] ?? {};

          final double precioVenta = _asDouble(invData['precio_venta']);
          final int perd = (_perdidaTotal[nombre] ?? 0).clamp(0, cantAlquilada).toInt();
          final int rep = (_reparacion[nombre] ?? 0).clamp(0, cantAlquilada - perd).toInt();
          final int devueltoBien = cantAlquilada - perd - rep;

          if (perd > 0) {
            penalizacionItems.add({
              "tipo": "perdida_total",
              "ref": path,
              "nombre": nombre,
              "cantidad": perd,
              "precioVenta": precioVenta,
              "subtotal": perd * precioVenta,
            });
          }
          if (rep > 0) {
            penalizacionItems.add({
              "tipo": "reparacion",
              "ref": path,
              "nombre": nombre,
              "cantidad": rep,
              "precioVenta": precioVenta,
              "subtotal": rep * (precioVenta * 0.5),
            });
          }

              final Map<String, dynamic> updateData = {
                "updatedAt": FieldValue.serverTimestamp(),
              };

              // ✅ Siempre devolver al stock los que regresaron bien
              if (devueltoBien > 0) {
                updateData["stock"] = FieldValue.increment(devueltoBien);
                updateData["estado"] = "Disponible";
              }

              // ✅ Los dañados que requieren reparación van al campo en_reparacion
              if (rep > 0) {
                updateData["en_reparacion"] = FieldValue.increment(rep);
              }

              // ✅ Las pérdidas totales se registran en un campo separado
              if (perd > 0) {
                updateData["perdidas"] = FieldValue.increment(perd);
              }

              tx.update(ref, updateData);
        }

        final double retraso = _asDouble(_montoRetrasoCtrl.text);
        if (retraso > 0) {
          penalizacionItems.add({
            "tipo": "retraso",
            "nombre": "Penalización por atraso",
            "cantidad": 1,
            "precioVenta": retraso,
            "subtotal": retraso,
          });
        }

        final double descuento = _asDouble(_descuentoCtrl.text);

        final penalizacionData = {
          "items": penalizacionItems,
          "retraso": retraso,
          "descuento": descuento,
          "subtotal": _subtotal,
          "total": _total,
          "createdAt": FieldValue.serverTimestamp(),
        };

        String nuevoEstado;
        if (penalizacionItems.any((i) => i["tipo"] != "retraso")) {
          nuevoEstado = "Penalizado";
        } else if (retraso > 0) {
          nuevoEstado = "Devuelto con atraso";
        } else {
          nuevoEstado = "Devuelto a tiempo";
        }

        tx.update(alquilerRef, {
          "penalizacion": penalizacionData,
          "precioTotal": (_asDouble(alqData?['precioTotal'])) + _total,
          "estado": nuevoEstado,
          "fechaDevolucionReal": FieldValue.serverTimestamp(),
          "updatedAt": FieldValue.serverTimestamp(),
        });
      });

      if (!mounted) return;
      Navigator.of(context).pop();
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Penalización registrada.")),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error al guardar penalización: $e")),
      );
    }
  }

  @override
  void dispose() {
    _montoRetrasoCtrl.dispose();
    _descuentoCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_cargando) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text("Registrar penalización")),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_articulos.isEmpty)
            const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: Text(
                "No se encontraron artículos en este alquiler.",
                style: TextStyle(fontStyle: FontStyle.italic),
              ),
            ),
              if (!_soloAtraso)
                for (var art in _articulos) ...[
                  Text(
                    "${art['nombre']} (venta: S/. ${_asDouble(art['precio_venta']).toStringAsFixed(2)})",
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 6),
 Row(
  mainAxisAlignment: MainAxisAlignment.spaceBetween,
  children: [
    if (widget.opciones.contains("perdida"))
      Expanded(
        child: Card(
          elevation: 1,
          margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
          child: Padding(
            padding: const EdgeInsets.all(8.0),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.remove_circle_outline),
                  onPressed: () {
                    final maxCant = _asInt(art['cantidad']);
                    final current = _perdidaTotal[art['nombre']] ?? 0;
                    final rep = _reparacion[art['nombre']] ?? 0;
                    if (current > 0) {
                      setState(() {
                        // ✅ No permite que la suma pérdida + reparación exceda
                        _perdidaTotal[art['nombre']] =
                            (current - 1).clamp(0, maxCant - rep);
                      });
                      _recalcular();
                    }
                  },
                ),
                Expanded(
                  child: Center(
                    child: Text(
                      "${_perdidaTotal[art['nombre']] ?? 0}",
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.add_circle_outline),
                  onPressed: () {
                    final maxCant = _asInt(art['cantidad']);
                    final current = _perdidaTotal[art['nombre']] ?? 0;
                    final rep = _reparacion[art['nombre']] ?? 0;
                    if (current + rep < maxCant) {
                      setState(() {
                        _perdidaTotal[art['nombre']] = current + 1;
                      });
                      _recalcular();
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    if (widget.opciones.contains("reparacion"))
      Expanded(
        child: Card(
          elevation: 1,
          margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
          child: Padding(
            padding: const EdgeInsets.all(8.0),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.remove_circle_outline),
                  onPressed: () {
                    final maxCant = _asInt(art['cantidad']);
                    final current = _reparacion[art['nombre']] ?? 0;
                    final perd = _perdidaTotal[art['nombre']] ?? 0;
                    if (current > 0) {
                      setState(() {
                        _reparacion[art['nombre']] =
                            (current - 1).clamp(0, maxCant - perd);
                      });
                      _recalcular();
                    }
                  },
                ),
                Expanded(
                  child: Center(
                    child: Text(
                      "${_reparacion[art['nombre']] ?? 0}",
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.add_circle_outline),
                  onPressed: () {
                    final maxCant = _asInt(art['cantidad']);
                    final current = _reparacion[art['nombre']] ?? 0;
                    final perd = _perdidaTotal[art['nombre']] ?? 0;
                    if (current + perd < maxCant) {
                      setState(() {
                        _reparacion[art['nombre']] = current + 1;
                      });
                      _recalcular();
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      ),
  ],
),



                  const Divider(),
                ],


           if (_esAtraso || _soloAtraso) ...[
            TextFormField(
              controller: _montoRetrasoCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: "Penalización por atraso",
                prefixText: "S/. ",
                border: OutlineInputBorder(),
                hintText: "Ingrese monto",
              ),
              onChanged: (_) => _recalcular(),
            ),
            const SizedBox(height: 12),
          ],
          TextFormField(
            controller: _descuentoCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: "Descuento",
              prefixText: "S/. ",
              border: OutlineInputBorder(),
            ),
            onChanged: (_) => _recalcular(),
          ),
          const SizedBox(height: 16),
          Text("Subtotal: S/. ${_subtotal.toStringAsFixed(2)}"),
          Text(
            "Total: S/. ${_total.toStringAsFixed(2)}",
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _guardarPenalizacion,
            icon: const Icon(Icons.save),
            label: const Text("Guardar penalización"),
          ),
        ],
      ),
    );
  }
}
