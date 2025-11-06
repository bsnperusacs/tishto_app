// lib/modulos/pedidos/pagina_pedidos.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:url_launcher/url_launcher.dart';

class PaginaPedidos extends StatefulWidget {
  const PaginaPedidos({super.key});

  @override
  State<PaginaPedidos> createState() => _PaginaPedidosState();
}

class _PaginaPedidosState extends State<PaginaPedidos> {
  final _formKey = GlobalKey<FormState>();

  final TextEditingController _nombreCtrl = TextEditingController();
  final TextEditingController _telefonoCtrl =
      TextEditingController(text: "987654321"); // simulado
  final TextEditingController _cantidadCtrl = TextEditingController();
  final TextEditingController _notasCtrl = TextEditingController();
  DateTime? _fechaEntrega;

  String? _categoriaSeleccionada;
  String? _subcategoriaSeleccionada;

  Future<void> _enviarPedido() async {
    if (!_formKey.currentState!.validate()) return;

    final pedidoData = {
      "nombre": _nombreCtrl.text,
      "telefono": _telefonoCtrl.text,
      "categoria": _categoriaSeleccionada,
      "subcategoria": _subcategoriaSeleccionada,
      "cantidad": int.tryParse(_cantidadCtrl.text) ?? 1,
      "fechaEntrega":
          _fechaEntrega != null ? Timestamp.fromDate(_fechaEntrega!) : null,
      "notas": _notasCtrl.text,
      "createdAt": FieldValue.serverTimestamp(),
    };

    await FirebaseFirestore.instance.collection("pedidos").add(pedidoData);

    final mensaje = """
Hola Confecciones y Alquileres de Vestuario TISHTO,
Deseo hacer un pedido de confección:

👤 Cliente: ${_nombreCtrl.text}
📞 Teléfono: ${_telefonoCtrl.text}
👗 Categoría: $_categoriaSeleccionada
📌 Subcategoría: $_subcategoriaSeleccionada
🔢 Cantidad: ${_cantidadCtrl.text}
📅 Fecha tentativa: ${_fechaEntrega != null ? _fechaEntrega.toString().split(" ")[0] : "No indicada"}
📝 Notas: ${_notasCtrl.text}
""";

    final url =
        "https://wa.me/51900120286?text=${Uri.encodeComponent(mensaje)}";

    if (await canLaunchUrl(Uri.parse(url))) {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Pedido de Confección")),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              TextFormField(
                controller: _nombreCtrl,
                decoration: const InputDecoration(
                  labelText: "Nombre del cliente",
                  border: OutlineInputBorder(),
                ),
                validator: (v) =>
                    v == null || v.isEmpty ? "Campo obligatorio" : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _telefonoCtrl,
                readOnly: true,
                decoration: const InputDecoration(
                  labelText: "Teléfono (autocargado)",
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),

              // -------- Dropdown Categoría --------
              StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('categorias')
                    .snapshots(),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final categorias = snapshot.data!.docs;

                  return DropdownButtonFormField<String>(
                    initialValue: _categoriaSeleccionada,
                    decoration: const InputDecoration(
                      labelText: "Categoría",
                      border: OutlineInputBorder(),
                    ),
                    items: categorias.map((doc) {
                      final nombre = (doc['nombre'] ?? doc.id) as String;
                      return DropdownMenuItem<String>(
                        value: doc.id,
                        child: Text(nombre),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() {
                        _categoriaSeleccionada = value;
                        _subcategoriaSeleccionada = null;
                      });
                    },
                    validator: (v) => v == null || v.isEmpty
                        ? "Seleccione una categoría"
                        : null,
                  );
                },
              ),
              const SizedBox(height: 16),

              // -------- Dropdown Subcategoría (lee array del doc) --------
              if (_categoriaSeleccionada != null)
                StreamBuilder<DocumentSnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('categorias')
                      .doc(_categoriaSeleccionada)
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    final data =
                        snapshot.data!.data() as Map<String, dynamic>?;
                    final subcategorias =
                        List<String>.from(data?['subcategorias'] ?? []);

                    return DropdownButtonFormField<String>(
                      initialValue: _subcategoriaSeleccionada,
                      decoration: const InputDecoration(
                        labelText: "Subcategoría",
                        border: OutlineInputBorder(),
                      ),
                      items: subcategorias.map((sub) {
                        return DropdownMenuItem<String>(
                          value: sub,
                          child: Text(sub),
                        );
                      }).toList(),
                      onChanged: (value) {
                        setState(() {
                          _subcategoriaSeleccionada = value;
                        });
                      },
                      validator: (v) => v == null || v.isEmpty
                          ? "Seleccione una subcategoría"
                          : null,
                    );
                  },
                ),
              const SizedBox(height: 16),

              TextFormField(
                controller: _cantidadCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: "Cantidad",
                  border: OutlineInputBorder(),
                ),
                validator: (v) =>
                    v == null || v.isEmpty ? "Campo obligatorio" : null,
              ),
              const SizedBox(height: 16),

              ElevatedButton.icon(
                onPressed: () async {
                  final fecha = await showDatePicker(
                    context: context,
                    initialDate: DateTime.now(),
                    firstDate: DateTime.now(),
                    lastDate: DateTime.now().add(const Duration(days: 365)),
                  );
                  if (fecha != null) {
                    setState(() {
                      _fechaEntrega = fecha;
                    });
                  }
                },
                icon: const Icon(Icons.calendar_today),
                label: Text(
                  _fechaEntrega == null
                      ? "Seleccionar fecha de entrega"
                      : "Fecha: ${_fechaEntrega!.toLocal().toString().split(" ")[0]}",
                ),
              ),
              const SizedBox(height: 16),

              TextFormField(
                controller: _notasCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: "Notas adicionales",
                  hintText:
                      "Ejemplo: Elaboración urgente para ensayos de aniversario...",
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 24),

              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _enviarPedido,
                  icon: const Icon(Icons.send),
                  label: const Text("Realizar pedido"),
                ),
              )
            ],
          ),
        ),
      ),
    );
  }
}
