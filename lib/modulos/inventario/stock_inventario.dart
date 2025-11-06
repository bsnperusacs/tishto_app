// lib/modulos/inventario/stock_inventario.dart

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class StockInventario extends StatefulWidget {
  final String articuloId;
  final int stockActual;

  const StockInventario({
    super.key,
    required this.articuloId,
    required this.stockActual,
  });

  @override
  State<StockInventario> createState() => _StockInventarioState();
}

class _StockInventarioState extends State<StockInventario> {
  final _formKey = GlobalKey<FormState>();
  final _cantidadCtrl = TextEditingController();
  String _tipo = "entrada";

  final _db = FirebaseFirestore.instance;

  Future<void> _guardarMovimiento() async {
    final cant = int.tryParse(_cantidadCtrl.text) ?? 0;
    if (cant <= 0) return;

    int nuevoStock =
        _tipo == "entrada" ? widget.stockActual + cant : widget.stockActual - cant;

    await _db.collection("inventario").doc(widget.articuloId).update({
      "stock": nuevoStock,
      "ultima_actualizacion": DateTime.now(),
    });

    await _db
        .collection("inventario")
        .doc(widget.articuloId)
        .collection("movimientos_stock")
        .add({
      "tipo": _tipo,
      "cantidad": cant,
      "fecha": DateTime.now(),
      "stock_resultante": nuevoStock,
    });

    if (!mounted) return;
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Movimiento de Stock")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              DropdownButtonFormField(
                initialValue: _tipo,
                items: const [
                  DropdownMenuItem(value: "entrada", child: Text("Entrada (+)")),
                  DropdownMenuItem(value: "salida", child: Text("Salida (-)")),
                ],
                onChanged: (val) => setState(() => _tipo = val.toString()),
                decoration: const InputDecoration(labelText: "Tipo de movimiento"),
              ),
              TextFormField(
                controller: _cantidadCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: "Cantidad"),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _guardarMovimiento,
                child: const Text("Guardar movimiento"),
              )
            ],
          ),
        ),
      ),
    );
  }
}
