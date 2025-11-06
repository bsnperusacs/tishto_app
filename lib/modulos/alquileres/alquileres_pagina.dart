// lib/modulos/alquileres/alquileres_pagina.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'alquiler_detalle.dart';
import 'agregar_alquiler.dart';
import 'tarjeta_alquiler.dart';

enum EstadoAlquiler { todos, enCurso, devueltos, penalizado }

class AlquileresPagina extends StatefulWidget {
  const AlquileresPagina({super.key});

  @override
  State<AlquileresPagina> createState() => _AlquileresPaginaState();
}

class _AlquileresPaginaState extends State<AlquileresPagina> {
  final _buscadorCtrl = TextEditingController();
  EstadoAlquiler _filtroEstado = EstadoAlquiler.todos;
  DateTime? _desde;
  DateTime? _hasta;

  @override
  void dispose() {
    _buscadorCtrl.dispose();
    super.dispose();
  }

  Query<Map<String, dynamic>> _baseQuery() {
    Query<Map<String, dynamic>> q = FirebaseFirestore.instance
        .collection('alquileres')
        .orderBy('fechaInicio', descending: true);

    // Filtros por estado (incluye legacy "Activo" en En curso)
    switch (_filtroEstado) {
      case EstadoAlquiler.enCurso:
        q = q.where('estado', whereIn: ['En curso', 'Activo']);
        break;
      case EstadoAlquiler.devueltos:
        q = q.where('estado',
            whereIn: ['Devuelto a tiempo', 'Devuelto con atraso']);
        break;
      case EstadoAlquiler.penalizado:
        q = q.where('estado', isEqualTo: 'Penalizado');
        break;
      case EstadoAlquiler.todos:
        break;
    }

    if (_desde != null) {
      q = q.where(
        'fechaInicio',
        isGreaterThanOrEqualTo: Timestamp.fromDate(
          DateTime(_desde!.year, _desde!.month, _desde!.day),
        ),
      );
    }
    if (_hasta != null) {
      final limiteExcl =
          DateTime(_hasta!.year, _hasta!.month, _hasta!.day).add(
        const Duration(days: 1),
      );
      q = q.where('fechaInicio', isLessThan: Timestamp.fromDate(limiteExcl));
    }

    return q;
  }

  Future<void> _pickFecha({required bool esDesde}) async {
    final now = DateTime.now();
    final current = esDesde ? (_desde ?? now) : (_hasta ?? now);
    final result = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year + 5),
      helpText: esDesde ? 'Selecciona fecha DESDE' : 'Selecciona fecha HASTA',
    );
    if (!mounted) return;
    setState(() {
      if (result == null) return;
      if (esDesde) {
        _desde = result;
      } else {
        _hasta = result;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final dateFmt = DateFormat('dd/MM/yyyy');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Alquileres'),
        actions: [
          IconButton(
            tooltip: 'Limpiar filtros',
            onPressed: () {
              setState(() {
                _buscadorCtrl.clear();
                _filtroEstado = EstadoAlquiler.todos;
                _desde = null;
                _hasta = null;
              });
            },
            icon: const Icon(Icons.filter_alt_off),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final navigator = Navigator.of(context);
          final messenger = ScaffoldMessenger.of(context);
          final creado = await navigator.push(
            MaterialPageRoute(
              builder: (_) => const AgregarAlquilerPage(),
            ),
          );
          if (!mounted) return;
          if (creado == true) {
            messenger.showSnackBar(
              const SnackBar(content: Text('Alquiler creado')),
            );
          }
        },
        icon: const Icon(Icons.add),
        label: const Text('Nuevo alquiler'),
      ),
      body: Column(
        children: [
          // buscador + filtro estado
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _buscadorCtrl,
                    decoration: InputDecoration(
                      contentPadding:
                          const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
                      prefixIcon: const Icon(Icons.search),
                      hintText: 'Buscar por cliente o notas…',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                const SizedBox(width: 12),
                DropdownButton<EstadoAlquiler>(
                  value: _filtroEstado,
                  onChanged: (v) =>
                      setState(() => _filtroEstado = v ?? EstadoAlquiler.todos),
                  items: const [
                    DropdownMenuItem(
                        value: EstadoAlquiler.todos, child: Text('Todos')),
                    DropdownMenuItem(
                        value: EstadoAlquiler.enCurso, child: Text('En curso')),
                    DropdownMenuItem(
                        value: EstadoAlquiler.devueltos,
                        child: Text('Devueltos')),
                    DropdownMenuItem(
                        value: EstadoAlquiler.penalizado,
                        child: Text('Penalizados')),
                  ],
                ),
              ],
            ),
          ),
          // rango de fechas
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pickFecha(esDesde: true),
                    icon: const Icon(Icons.date_range),
                    label: Text(
                      _desde == null
                          ? 'Desde'
                          : 'Desde: ${dateFmt.format(_desde!)}',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pickFecha(esDesde: false),
                    icon: const Icon(Icons.event),
                    label: Text(
                      _hasta == null
                          ? 'Hasta'
                          : 'Hasta: ${dateFmt.format(_hasta!)}',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          // lista
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _baseQuery().snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(child: Text('Error: ${snapshot.error}'));
                }
                final docs = snapshot.data?.docs ?? [];

                final texto = _buscadorCtrl.text.trim().toLowerCase();
                final filtrados = docs.where((d) {
                  if (texto.isEmpty) return true;
                  final cliente =
                      (d.data()['cliente'] ?? '').toString().toLowerCase();
                  final notas =
                      (d.data()['notas'] ?? '').toString().toLowerCase();
                  return cliente.contains(texto) || notas.contains(texto);
                }).toList();

                if (filtrados.isEmpty) {
                  return const Center(child: Text('Sin resultados'));
                }

                return ListView.separated(
                  padding: const EdgeInsets.all(12),
                  itemCount: filtrados.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, i) {
                    final data = filtrados[i].data();
                    return Card(
                      elevation: 0,
                      color: Theme.of(context).colorScheme.surface,
                      clipBehavior: Clip.antiAlias,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: TarjetaAlquiler(
                        alquilerId: filtrados[i].id,
                        data: data,
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) =>
                                  AlquilerDetallePage(alquilerId: filtrados[i].id),
                            ),
                          );
                        },
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
