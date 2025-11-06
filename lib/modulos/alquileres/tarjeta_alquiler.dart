// lib/modulos/alquileres/tarjeta_alquiler.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class TarjetaAlquiler extends StatelessWidget {
  final String alquilerId;
  final Map<String, dynamic> data;
  final VoidCallback? onTap;

  const TarjetaAlquiler({
    super.key,
    required this.alquilerId,
    required this.data,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final df = DateFormat('dd/MM/yyyy');

    final cliente = (data['cliente'] ?? '—').toString();
    final estadoRaw = (data['estado'] ?? '—').toString();
    final inicio = (data['fechaInicio'] as Timestamp?)?.toDate();
    final devol = (data['fechaDevolucion'] as Timestamp?)?.toDate();
    final double precio = (data['precioTotal'] is num)
        ? (data['precioTotal'] as num).toDouble()
        : 0.0;

    // ===== Mapeo de estados (incluye legacy "Activo" -> "En curso") =====
    String estado = estadoRaw;
    if (estadoRaw == 'Activo') estado = 'En curso';

    IconData icono = Icons.schedule;
    Color color = Colors.grey;

    switch (estado) {
      case 'En curso':
        icono = Icons.play_circle_fill_rounded;
        color = Colors.blue;
        break;
      case 'Devuelto a tiempo':
        icono = Icons.check_circle_rounded;
        color = Colors.green;
        break;
      case 'Devuelto con atraso':
        icono = Icons.access_time_filled_rounded;
        color = Colors.orange;
        break;
      case 'Penalizado':
        icono = Icons.report_rounded;
        color = Colors.red;
        break;
      case 'Pendiente':
      case 'Creado':
        icono = Icons.hourglass_bottom_rounded;
        color = Colors.brown;
        break;
      default:
        icono = Icons.info_rounded;
        color = Colors.grey;
    }

    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      leading: CircleAvatar(
        radius: 22,
        backgroundColor: color.withValues(alpha: 0.12),
        foregroundColor: color,
        child: Icon(icono),
      ),
      // Fila superior: Estado (izq) + Precio (der)
      title: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(
              estado,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: color,
                fontSize: 18,
              ),
            ),
          ),
          Text(
            'S/. ${precio.toStringAsFixed(2)}',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ],
      ),
      // Debajo: Cliente + Rango de fechas (2 líneas)
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Text(
          'Cliente: $cliente\n'
          'Del ${inicio != null ? df.format(inicio) : '—'} '
          'al ${devol != null ? df.format(devol) : '—'}',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      isThreeLine: true,
    );
  }
}
