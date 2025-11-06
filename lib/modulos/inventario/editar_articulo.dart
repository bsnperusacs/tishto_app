// lib/modulos/inventario/editar_articulo.dart

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';

class EditarArticulo extends StatefulWidget {
  final String articuloId;
  final Map<String, dynamic> data;

  const EditarArticulo({
    super.key,
    required this.articuloId,
    required this.data,
  });

  @override
  State<EditarArticulo> createState() => _EditarArticuloState();
}

class _EditarArticuloState extends State<EditarArticulo> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _nombreCtrl;
  late TextEditingController _precioCostoCtrl;
  late TextEditingController _precioAlquilerCtrl;
  late TextEditingController _precioVentaCtrl;
  late TextEditingController _stockCtrl;
  late TextEditingController _tallaCtrl;
  late TextEditingController _detallesCtrl;

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  String? _imagenPrincipalUrl;
  File? _nuevaImagenPrincipal;

  List<String> _imagenesExtrasUrls = [];
  final List<File> _nuevasImagenesExtras = [];
  final _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    final d = widget.data;
    _nombreCtrl = TextEditingController(text: d["nombre"]);
    _precioCostoCtrl =
        TextEditingController(text: d["precio_costo"]?.toString() ?? "");
    _precioAlquilerCtrl =
        TextEditingController(text: d["precio_alquiler"]?.toString() ?? "");
    _precioVentaCtrl =
        TextEditingController(text: d["precio_venta"]?.toString() ?? "");
    _stockCtrl = TextEditingController(text: d["stock"]?.toString() ?? "");
    _tallaCtrl = TextEditingController(text: d["talla"] ?? "");
    _detallesCtrl = TextEditingController(text: d["detalles"] ?? "");

    _imagenPrincipalUrl = d["imagen_url"];
    _imagenesExtrasUrls = List<String>.from(d["imagenes_extra"] ?? []);
  }

  Future<String> _subirImagen(File archivo, String nombre) async {
    final ref = FirebaseStorage.instance
        .ref()
        .child('inventario/$nombre-${DateTime.now().millisecondsSinceEpoch}.jpg');
    await ref.putFile(archivo);
    return await ref.getDownloadURL();
  }

  Future<void> _guardarCambios() async {
    if (!_formKey.currentState!.validate()) return;

    // Imagen principal
    String? urlPrincipal = _imagenPrincipalUrl;
    if (_nuevaImagenPrincipal != null) {
      urlPrincipal = await _subirImagen(_nuevaImagenPrincipal!, "principal");
    }

    // Subir nuevas imágenes extra
    for (var i = 0; i < _nuevasImagenesExtras.length; i++) {
      final url = await _subirImagen(_nuevasImagenesExtras[i], "extra$i");
      _imagenesExtrasUrls.add(url);
    }

    await _db.collection("inventario").doc(widget.articuloId).update({
      "nombre": _nombreCtrl.text,
      "precio_costo": double.tryParse(_precioCostoCtrl.text) ?? 0,
      "precio_alquiler": double.tryParse(_precioAlquilerCtrl.text) ?? 0,
      "precio_venta": double.tryParse(_precioVentaCtrl.text),
      "stock": int.tryParse(_stockCtrl.text) ?? 0,
      "talla": _tallaCtrl.text,
      "detalles": _detallesCtrl.text,
      "imagen_url": urlPrincipal,
      "imagenes_extra": _imagenesExtrasUrls,
      "ultima_actualizacion": DateTime.now(),
    });

    if (!mounted) return;
    Navigator.pop(context);
  }

  Future<void> _seleccionarImagenPrincipal() async {
    final picked = await _picker.pickImage(source: ImageSource.gallery);
    if (picked != null) {
      setState(() {
        _nuevaImagenPrincipal = File(picked.path);
      });
    }
  }

  Future<void> _agregarImagenExtra() async {
    final picked = await _picker.pickImage(source: ImageSource.gallery);
    if (picked != null) {
      setState(() {
        _nuevasImagenesExtras.add(File(picked.path));
      });
    }
  }

  void _eliminarImagenExtra(int index, {bool esNueva = false}) {
    setState(() {
      if (esNueva) {
        _nuevasImagenesExtras.removeAt(index);
      } else {
        _imagenesExtrasUrls.removeAt(index);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Editar Artículo")),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(
                  controller: _nombreCtrl,
                  decoration: const InputDecoration(labelText: "Nombre")),
              TextFormField(
                  controller: _precioCostoCtrl,
                  keyboardType: TextInputType.number,
                  decoration:
                      const InputDecoration(labelText: "Precio costo (S/.)")),
              TextFormField(
                  controller: _precioAlquilerCtrl,
                  keyboardType: TextInputType.number,
                  decoration:
                      const InputDecoration(labelText: "Precio alquiler (S/.)")),
              TextFormField(
                  controller: _precioVentaCtrl,
                  keyboardType: TextInputType.number,
                  decoration:
                      const InputDecoration(labelText: "Precio venta (S/.)")),
              TextFormField(
                  controller: _stockCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: "Stock")),
              TextFormField(
                  controller: _tallaCtrl,
                  decoration: const InputDecoration(labelText: "Talla")),
              TextFormField(
                  controller: _detallesCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: "Detalles")),
              const SizedBox(height: 20),

              // Imagen principal
              const Text("Imagen principal:"),
              _nuevaImagenPrincipal != null
                  ? Image.file(_nuevaImagenPrincipal!, height: 120)
                  : (_imagenPrincipalUrl != null
                      ? Image.network(_imagenPrincipalUrl!, height: 120)
                      : const Text("Sin imagen principal")),
              TextButton.icon(
                onPressed: _seleccionarImagenPrincipal,
                icon: const Icon(Icons.photo_camera),
                label: const Text("Cambiar imagen principal"),
              ),
              const SizedBox(height: 20),

              // Imágenes extra
              const Text("Imágenes secundarias:"),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ..._imagenesExtrasUrls.asMap().entries.map((e) => Stack(
                        children: [
                          Image.network(e.value,
                              height: 80, width: 80, fit: BoxFit.cover),
                          Positioned(
                            right: 0,
                            top: 0,
                            child: IconButton(
                              icon: const Icon(Icons.close,
                                  size: 18, color: Colors.red),
                              onPressed: () =>
                                  _eliminarImagenExtra(e.key, esNueva: false),
                            ),
                          ),
                        ],
                      )),
                  ..._nuevasImagenesExtras.asMap().entries.map((e) => Stack(
                        children: [
                          Image.file(e.value,
                              height: 80, width: 80, fit: BoxFit.cover),
                          Positioned(
                            right: 0,
                            top: 0,
                            child: IconButton(
                              icon: const Icon(Icons.close,
                                  size: 18, color: Colors.red),
                              onPressed: () =>
                                  _eliminarImagenExtra(e.key, esNueva: true),
                            ),
                          ),
                        ],
                      )),
                ],
              ),
              TextButton.icon(
                onPressed: _agregarImagenExtra,
                icon: const Icon(Icons.add_photo_alternate),
                label: const Text("Agregar imagen secundaria"),
              ),
              const SizedBox(height: 20),

              ElevatedButton(
                  onPressed: _guardarCambios,
                  child: const Text("Guardar cambios")),
            ],
          ),
        ),
      ),
    );
  }
}
