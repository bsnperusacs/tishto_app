import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'seleccionar_articulos.dart';

class AgregarAlquilerPage extends StatefulWidget {
  const AgregarAlquilerPage({super.key});

  @override
  State<AgregarAlquilerPage> createState() => _AgregarAlquilerPageState();
}

class _AgregarAlquilerPageState extends State<AgregarAlquilerPage> {
  final _formKey = GlobalKey<FormState>();
  final _clienteCtrl = TextEditingController();
  final _notasCtrl = TextEditingController();
  final _descuentoCtrl = TextEditingController();

  final List<Map<String, dynamic>> _articulosSeleccionados = [];

  DateTime _fechaInicio = DateTime.now();
  DateTime _fechaDevolucion = DateTime.now().add(const Duration(days: 3));

  @override
  void initState() {
    super.initState();
    _descuentoCtrl.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _clienteCtrl.dispose();
    _notasCtrl.dispose();
    _descuentoCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate({required bool inicio}) async {
    final base = inicio ? _fechaInicio : _fechaDevolucion;
    final picked = await showDatePicker(
      context: context,
      initialDate: base,
      firstDate: DateTime(2000),
      lastDate: DateTime(DateTime.now().year + 5),
    );
    if (picked != null) {
      setState(() {
        if (inicio) {
          _fechaInicio = picked;
          if (_fechaDevolucion.isBefore(_fechaInicio)) {
            _fechaDevolucion = _fechaInicio.add(const Duration(days: 1));
          }
        } else {
          _fechaDevolucion = picked;
        }
      });
    }
  }

  Future<void> _seleccionarArticulos() async {
    final seleccionados = await Navigator.of(context).push<List<Map<String, dynamic>>>(
      MaterialPageRoute(
        builder: (_) => const SeleccionarArticulosPage(),
      ),
    );

    if (seleccionados != null && seleccionados.isNotEmpty) {
      setState(() {
        _articulosSeleccionados.addAll(seleccionados);
      });
    }
  }

  double get _subtotal {
    return _articulosSeleccionados.fold(0.0, (t, a) {
      return t + ((a['precioUnitario'] ?? 0.0) * (a['cantidad'] ?? 0));
    });
  }

  double get _descuento {
    final d = double.tryParse(_descuentoCtrl.text.replaceAll(',', '.')) ?? 0.0;
    return d < 0 ? 0.0 : d;
  }

  double get _totalFinal => _subtotal - _descuento;

  Future<void> _guardar() async {
    if (!_formKey.currentState!.validate()) return;
    if (_articulosSeleccionados.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Selecciona al menos un artículo')),
      );
      return;
    }

    try {
      await FirebaseFirestore.instance.runTransaction((tx) async {
        // 1. Verificar inventarios
        for (var art in _articulosSeleccionados) {
          final ref = art['ref'] as DocumentReference<Map<String, dynamic>>;
          final invSnap = await tx.get(ref);

          if (!invSnap.exists) throw Exception('Artículo no existe');
          final data = invSnap.data()!;
          if ((data['estado'] ?? '') != 'Disponible') {
            throw Exception('El artículo ${art['nombre']} no está disponible');
          }
          final stockActual = (data['stock'] ?? 0) as int;
          final cantSolicitada = art['cantidad'] as int;
          if (cantSolicitada > stockActual) {
            throw Exception('Stock insuficiente de ${art['nombre']}');
          }
        }

        // 2. Crear alquiler
        final alquilerRef = FirebaseFirestore.instance.collection('alquileres').doc();
        tx.set(alquilerRef, {
          'cliente': _clienteCtrl.text.trim(),
          'articulos': _articulosSeleccionados.map((a) => {
            'ref': a['ref'],
            'nombre': a['nombre'],
            'cantidad': a['cantidad'],
            'precioUnitario': a['precioUnitario'],
          }).toList(),
          'fechaInicio': Timestamp.fromDate(DateTime(_fechaInicio.year, _fechaInicio.month, _fechaInicio.day)),
          'fechaDevolucion': Timestamp.fromDate(DateTime(_fechaDevolucion.year, _fechaDevolucion.month, _fechaDevolucion.day)),
          'subtotal': _subtotal,
          'descuento': _descuento,
          'precioTotal': _totalFinal,
          'estado': 'Activo',
          'notas': _notasCtrl.text.trim(),
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });

        // 3. Descontar stock con incrementos
        for (var art in _articulosSeleccionados) {
          final ref = art['ref'] as DocumentReference<Map<String, dynamic>>;
          final cant = art['cantidad'] as int;

          tx.update(ref, {
            'stock': FieldValue.increment(-cant),
            'estado': (cant > 0) ? 'Disponible' : 'Alquilado',
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }
      });

      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al guardar: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final df = DateFormat('dd/MM/yyyy');
    return Scaffold(
      appBar: AppBar(title: const Text('Nuevo alquiler')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              TextFormField(
                controller: _clienteCtrl,
                decoration: const InputDecoration(
                  labelText: 'Cliente',
                  border: OutlineInputBorder(),
                ),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Requerido' : null,
              ),
              const SizedBox(height: 12),
              const Text("Artículos seleccionados"),
              const SizedBox(height: 8),
              if (_articulosSeleccionados.isEmpty)
                const Text('Ninguno seleccionado')
              else
                Column(
                  children: _articulosSeleccionados.map((a) {
                    return Card(
                      child: ListTile(
                        leading: const Icon(Icons.check_circle, color: Colors.green),
                        title: Text(a['nombre']),
                        subtitle: Text("Cantidad: ${a['cantidad']} • Unit: S/. ${a['precioUnitario']}"),
                        trailing: Text("S/. ${(a['precioUnitario'] * a['cantidad']).toStringAsFixed(2)}"),
                      ),
                    );
                  }).toList(),
                ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _seleccionarArticulos,
                  icon: const Icon(Icons.add),
                  label: const Text("Agregar más artículos"),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _pickDate(inicio: true),
                      icon: const Icon(Icons.date_range),
                      label: Text('Inicio: ${df.format(_fechaInicio)}'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _pickDate(inicio: false),
                      icon: const Icon(Icons.event),
                      label: Text('Devolución: ${df.format(_fechaDevolucion)}'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _descuentoCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Descuento',
                  prefixText: 'S/. ',
                  border: OutlineInputBorder(),
                  hintText: "0",
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _notasCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Notas',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 24),
              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text("Subtotal: S/. $_subtotal"),
                      Text("Descuento: S/. $_descuento"),
                      const Divider(),
                      Text(
                        "Total: S/. $_totalFinal",
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: _guardar,
                icon: const Icon(Icons.save),
                label: const Text('Guardar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
