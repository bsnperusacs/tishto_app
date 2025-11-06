// lib/modulos/inventario/agregar_articulo.dart

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';

class AgregarArticulo extends StatefulWidget {
  const AgregarArticulo({super.key});

  @override
  State<AgregarArticulo> createState() => _AgregarArticuloState();
}

class _AgregarArticuloState extends State<AgregarArticulo> {
  final _formKey = GlobalKey<FormState>();

  // Controladores
  final _nombreCtrl = TextEditingController();
  final _tallaCtrl = TextEditingController();
  final _precioCostoCtrl = TextEditingController();       // ✅ NUEVO
  final _precioAlquilerCtrl = TextEditingController();
  final _precioVentaCtrl = TextEditingController();
  final _stockCtrl = TextEditingController();             // ✅ NUEVO
  final _detallesCtrl = TextEditingController();

  final db = FirebaseFirestore.instance;

  // Combos
  String? _categoriaSeleccionada;
  String? _subcategoriaSeleccionada;
  String? _condicionSeleccionada;
  String? _estadoSeleccionado;

  // Catálogo cargado desde Firestore
  final Map<String, List<String>> _categoriasMap = {};
  bool _cargandoCategorias = true;

  // Constantes
  static const String addCat = "__AGREGAR_CATEGORIA__";
  static const String addSub = "__AGREGAR_SUBCATEGORIA__";

  // Imágenes
  File? _imagenPrincipal;
  final List<File> _imagenesExtra = [];

  @override
  void initState() {
    super.initState();
    _cargarCategoriasDeFirestore();
  }

  Future<void> _cargarCategoriasDeFirestore() async {
    try {
      final snap = await db.collection('categorias').get();
      _categoriasMap.clear();
      for (final d in snap.docs) {
        final data = d.data();
        final nombre = (data['nombre'] ?? d.id) as String;
        final subs = List<String>.from(data['subcategorias'] ?? <String>[]);
        _categoriasMap[nombre] = subs;
      }
      setState(() => _cargandoCategorias = false);
    } catch (_) {
      setState(() => _cargandoCategorias = false);
    }
  }

  Future<void> _seleccionarImagen(bool principal) async {
    final picker = ImagePicker();
    final foto = await picker.pickImage(source: ImageSource.gallery, imageQuality: 75);
    if (foto != null) {
      setState(() {
        if (principal) {
          _imagenPrincipal = File(foto.path);
        } else {
          _imagenesExtra.add(File(foto.path));
        }
      });
    }
  }

  Future<String> _subirImagen(File archivo, String nombre) async {
    final ref = FirebaseStorage.instance
        .ref()
        .child('inventario/$nombre-${DateTime.now().millisecondsSinceEpoch}.jpg');
    await ref.putFile(archivo);
    return await ref.getDownloadURL();
    }

  Future<void> _guardarInventario() async {
    if (!_formKey.currentState!.validate()) return;

    // Imagen principal obligatoria
    if (_imagenPrincipal == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Debes seleccionar la imagen principal')),
      );
      return;
    }

    // Subir imagen principal
    final urlPrincipal = await _subirImagen(_imagenPrincipal!, "principal");

    // Subir imágenes extra
    final urlsExtra = <String>[];
    for (var i = 0; i < _imagenesExtra.length; i++) {
      final url = await _subirImagen(_imagenesExtra[i], "extra$i");
      urlsExtra.add(url);
    }

    // Guardar artículo
    await db.collection("inventario").add({
      "nombre": _nombreCtrl.text.trim(),
      "categoria": _categoriaSeleccionada,
      "subcategoria": _subcategoriaSeleccionada,
      "talla": _tallaCtrl.text.trim(),
      "condicion": _condicionSeleccionada,
      "estado": _estadoSeleccionado,
      "precio_costo": double.parse(_precioCostoCtrl.text),        // ✅ NUEVO
      "precio_alquiler": double.parse(_precioAlquilerCtrl.text),
      "precio_venta": double.parse(_precioVentaCtrl.text),
      "stock": int.parse(_stockCtrl.text),                         // ✅ NUEVO
      "detalles": _detallesCtrl.text.trim(),
      "imagen_url": urlPrincipal,
      "imagenes_extra": urlsExtra,
      "fecha_registro": DateTime.now(),
      "ultima_actualizacion": DateTime.now(),
    });

    // 🔹 Crear/actualizar categoría y subcategoría automáticamente
    if (_categoriaSeleccionada != null) {
      final catDoc = db.collection('categorias').doc(_categoriaSeleccionada); // id = nombre
      await catDoc.set({
        'nombre': _categoriaSeleccionada,
        if (_subcategoriaSeleccionada != null)
          'subcategorias': FieldValue.arrayUnion([_subcategoriaSeleccionada])
        else
          'subcategorias': FieldValue.arrayUnion(<String>[]),
      }, SetOptions(merge: true));
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Artículo registrado con éxito")),
    );

    _formKey.currentState!.reset();
    setState(() {
      _imagenPrincipal = null;
      _imagenesExtra.clear();
      _categoriaSeleccionada = null;
      _subcategoriaSeleccionada = null;
      _condicionSeleccionada = null;
      _estadoSeleccionado = null;
    });

    // refrescar catálogo por si es la primera vez
    await _cargarCategoriasDeFirestore();

    if (!mounted) return;
    Navigator.pop(context);
  }

  Future<void> _dialogoAgregarCategoria() async {
    final ctrl = TextEditingController();
    final nueva = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Agregar nueva categoría"),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(hintText: "Ej.: Vestimenta Especial"),
          autofocus: true,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Cancelar")),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, ctrl.text.trim()), child: const Text("Guardar")),
        ],
      ),
    );
    if (nueva != null && nueva.isNotEmpty) {
      setState(() {
        _categoriasMap.putIfAbsent(nueva, () => <String>[]);
        _categoriaSeleccionada = nueva;
        _subcategoriaSeleccionada = null;
      });
    }
  }

  Future<void> _dialogoAgregarSubcategoria() async {
    if (_categoriaSeleccionada == null) return;
    final ctrl = TextEditingController();
    final nueva = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text("Agregar subcategoría a ${_categoriaSeleccionada!}"),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(hintText: "Ej.: Poncho / Botín / Zampoña"),
          autofocus: true,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Cancelar")),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, ctrl.text.trim()), child: const Text("Guardar")),
        ],
      ),
    );
    if (nueva != null && nueva.isNotEmpty) {
      setState(() {
        final lista = _categoriasMap[_categoriaSeleccionada!] ?? <String>[];
        if (!lista.contains(nueva)) {
          lista.add(nueva);
          _categoriasMap[_categoriaSeleccionada!] = lista;
        }
        _subcategoriaSeleccionada = nueva;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final itemsCategorias = [
      ..._categoriasMap.keys
          .map((e) => DropdownMenuItem<String>(value: e, child: Text(e))),
      const DropdownMenuItem<String>(
        value: addCat,
        child: Text("⨁ Agregar nueva categoría"),
      ),
    ];

    final itemsSubcategorias = [
      ...((_categoriaSeleccionada != null
              ? _categoriasMap[_categoriaSeleccionada!] ?? <String>[]
              : <String>[]))
          .map((e) => DropdownMenuItem<String>(value: e, child: Text(e))),
      const DropdownMenuItem<String>(
        value: addSub,
        child: Text("⨁ Agregar nueva subcategoría"),
      ),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text("Agregar Artículo")),
      body: _cargandoCategorias
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Form(
                key: _formKey,
                child: Column(
                  children: [
                    // Nombre
                    TextFormField(
                      controller: _nombreCtrl,
                      decoration: const InputDecoration(labelText: "Nombre del artículo"),
                      validator: (v) => v!.trim().isEmpty ? "Ingrese nombre" : null,
                    ),
                    const SizedBox(height: 10),

                    // Categoría
                    DropdownButtonFormField<String>(
                      initialValue: _categoriaSeleccionada,
                      items: itemsCategorias,
                      onChanged: (v) async {
                        if (v == addCat) {
                          await _dialogoAgregarCategoria();
                        } else {
                          setState(() {
                            _categoriaSeleccionada = v;
                            _subcategoriaSeleccionada = null;
                          });
                        }
                      },
                      decoration: const InputDecoration(labelText: "Categoría"),
                      validator: (v) => (v == null || v.isEmpty || v == addCat)
                          ? "Seleccione una categoría"
                          : null,
                    ),
                    const SizedBox(height: 10),

                    // Subcategoría
                    DropdownButtonFormField<String>(
                      initialValue: _subcategoriaSeleccionada,
                      items: itemsSubcategorias,
                      onChanged: (_categoriaSeleccionada == null)
                          ? null
                          : (v) async {
                              if (v == addSub) {
                                await _dialogoAgregarSubcategoria();
                              } else {
                                setState(() => _subcategoriaSeleccionada = v);
                              }
                            },
                      decoration: const InputDecoration(labelText: "Subcategoría"),
                      validator: (v) => (_categoriaSeleccionada != null &&
                              (v == null || v.isEmpty || v == addSub))
                          ? "Seleccione una subcategoría"
                          : null,
                    ),
                    const SizedBox(height: 10),

                    // Talla
                    TextFormField(
                      controller: _tallaCtrl,
                      decoration: const InputDecoration(labelText: "Talla"),
                      validator: (v) => v!.trim().isEmpty ? "Campo obligatorio" : null,
                    ),
                    const SizedBox(height: 10),

                    // Condición
                    DropdownButtonFormField<String>(
                      initialValue: _condicionSeleccionada,
                      items: const [
                        DropdownMenuItem(value: "Nuevo", child: Text("Nuevo")),
                        DropdownMenuItem(value: "Usado", child: Text("Usado")),
                        DropdownMenuItem(value: "Restaurado", child: Text("Restaurado")),
                      ],
                      onChanged: (v) => setState(() => _condicionSeleccionada = v),
                      decoration: const InputDecoration(labelText: "Condición"),
                      validator: (v) => v == null ? "Campo obligatorio" : null,
                    ),
                    const SizedBox(height: 10),

                    // Estado
                    DropdownButtonFormField<String>(
                      initialValue: _estadoSeleccionado,
                      items: const [
                        DropdownMenuItem(value: "Disponible", child: Text("Disponible")),
                        DropdownMenuItem(value: "Alquilado", child: Text("Alquilado")),
                        DropdownMenuItem(value: "Reservado", child: Text("Reservado")),
                        DropdownMenuItem(value: "Dañado", child: Text("Dañado")),
                        DropdownMenuItem(value: "Solo venta", child: Text("Solo venta")),
                      ],
                      onChanged: (v) => setState(() => _estadoSeleccionado = v),
                      decoration: const InputDecoration(labelText: "Estado"),
                      validator: (v) => v == null ? "Campo obligatorio" : null,
                    ),
                    const SizedBox(height: 10),

                    // Precio costo (S/.)  ✅
                    TextFormField(
                      controller: _precioCostoCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: "Precio costo (S/.)",
                        prefixText: "S/. ",
                      ),
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) return "Campo obligatorio";
                        return double.tryParse(v) == null ? "Ingrese un número válido" : null;
                      },
                    ),
                    const SizedBox(height: 10),

                    // Precio alquiler (S/.)
                    TextFormField(
                      controller: _precioAlquilerCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: "Precio de alquiler (S/.)",
                        prefixText: "S/. ",
                      ),
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) return "Campo obligatorio";
                        return double.tryParse(v) == null ? "Ingrese un número válido" : null;
                      },
                    ),
                    const SizedBox(height: 10),

                    // Precio venta (S/.)
                    TextFormField(
                      controller: _precioVentaCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: "Precio de venta (S/.)",
                        prefixText: "S/. ",
                      ),
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) return "Campo obligatorio";
                        return double.tryParse(v) == null ? "Ingrese un número válido" : null;
                      },
                    ),
                    const SizedBox(height: 10),

                    // Stock  ✅
                    TextFormField(
                      controller: _stockCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: "Stock"),
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) return "Campo obligatorio";
                        return int.tryParse(v) == null ? "Ingrese un entero válido" : null;
                      },
                    ),
                    const SizedBox(height: 10),

                    // Detalles
                    TextFormField(
                      controller: _detallesCtrl,
                      maxLines: 3,
                      decoration: const InputDecoration(labelText: "Detalles"),
                      validator: (v) => v!.trim().isEmpty ? "Campo obligatorio" : null,
                    ),
                    const SizedBox(height: 20),

                    // Imagen principal (obligatoria)
                    _imagenPrincipal != null
                        ? Image.file(_imagenPrincipal!, height: 150)
                        : const Text("Sin imagen principal", style: TextStyle(color: Colors.red)),
                    ElevatedButton.icon(
                      onPressed: () => _seleccionarImagen(true),
                      icon: const Icon(Icons.camera_alt),
                      label: const Text("Seleccionar imagen principal"),
                    ),
                    const SizedBox(height: 20),

                    // Imágenes extra (opcionales)
                    Wrap(
                      spacing: 8,
                      children: _imagenesExtra.map((f) => Image.file(f, height: 80)).toList(),
                    ),
                    ElevatedButton.icon(
                      onPressed: () => _seleccionarImagen(false),
                      icon: const Icon(Icons.add_photo_alternate),
                      label: const Text("Agregar imagen extra"),
                    ),
                    const SizedBox(height: 20),

                    ElevatedButton(
                      onPressed: _guardarInventario,
                      child: const Text("Guardar en Inventario"),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
