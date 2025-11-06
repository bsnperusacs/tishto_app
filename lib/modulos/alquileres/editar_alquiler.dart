// lib/modulos/alquileres/editar_alquiler.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class EditarAlquilerPage extends StatefulWidget {
  final String alquilerId;
  const EditarAlquilerPage({super.key, required this.alquilerId});

  @override
  State<EditarAlquilerPage> createState() => _EditarAlquilerPageState();
}

class _EditarAlquilerPageState extends State<EditarAlquilerPage> {
  final _formKey = GlobalKey<FormState>();
  final _clienteCtrl = TextEditingController();
  final _precioCtrl = TextEditingController();
  final _notasCtrl = TextEditingController();
  DateTime? _inicio;
  DateTime? _devolucion;
  String _estado = 'Activo';

  List<Map<String, dynamic>> _articulos = [];
  bool _cargando = true;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('alquileres')
          .doc(widget.alquilerId)
          .get();

      final data = doc.data();
      if (data == null) {
        if (!mounted) return;
        Navigator.of(context).pop();
        return;
      }

      _clienteCtrl.text = data['cliente'] ?? '';
      _precioCtrl.text = (data['precioTotal'] ?? '').toString();
      _notasCtrl.text = data['notas'] ?? '';
      _inicio = (data['fechaInicio'] as Timestamp).toDate();
      _devolucion = (data['fechaDevolucion'] as Timestamp).toDate();
      _estado = data['estado'] ?? 'Activo';

      _articulos = List<Map<String, dynamic>>.from(data['articulos'] ?? []);
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  @override
  void dispose() {
    _clienteCtrl.dispose();
    _precioCtrl.dispose();
    _notasCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate({required bool inicio}) async {
    final base =
        inicio ? (_inicio ?? DateTime.now()) : (_devolucion ?? DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: base,
      firstDate: DateTime(2000),
      lastDate: DateTime(DateTime.now().year + 5),
    );
    if (picked != null) {
      setState(() {
        if (inicio) {
          _inicio = picked;
        } else {
          _devolucion = picked;
        }
      });
    }
  }

  Future<void> _guardar() async {
    if (!_formKey.currentState!.validate()) return;

    final alquilerRef = FirebaseFirestore.instance
        .collection('alquileres')
        .doc(widget.alquilerId);

    try {
      await alquilerRef.update({
        'notas': _notasCtrl.text.trim(),
        'fechaInicio': Timestamp.fromDate(
            DateTime(_inicio!.year, _inicio!.month, _inicio!.day)),
        'fechaDevolucion': Timestamp.fromDate(
            DateTime(_devolucion!.year, _devolucion!.month, _devolucion!.day)),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('No se pudo guardar: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final df = DateFormat('dd/MM/yyyy');
    if (_cargando) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Editar alquiler')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text("Artículos en este alquiler:"),
              const SizedBox(height: 8),
              Column(
                children: _articulos.map((a) {
                  return Card(
                    child: ListTile(
                      title: Text(a['nombre']),
                      subtitle: Text(
                          "Cantidad: ${a['cantidad']} • Unit: S/. ${a['precioUnitario']}"),
                      trailing: Text(
                          "S/. ${(a['precioUnitario'] * a['cantidad']).toStringAsFixed(2)}"),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _clienteCtrl,
                readOnly: true,
                decoration: const InputDecoration(
                  labelText: 'Cliente',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _pickDate(inicio: true),
                      icon: const Icon(Icons.date_range),
                      label: Text('Inicio: ${df.format(_inicio!)}'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _pickDate(inicio: false),
                      icon: const Icon(Icons.event),
                      label: Text('Devolución: ${df.format(_devolucion!)}'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _precioCtrl,
                readOnly: true,
                decoration: const InputDecoration(
                  labelText: 'Precio total',
                  prefixText: 'S/. ',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              Text("Estado actual: $_estado"),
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
              FilledButton.icon(
                onPressed: _guardar,
                icon: const Icon(Icons.save),
                label: const Text('Guardar cambios'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
