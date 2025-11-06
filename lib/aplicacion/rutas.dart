// lib/aplicacion/rutas.dart
import 'package:flutter/material.dart';
import '../modulos/inicio/inicio_pagina.dart';
import '../modulos/inventario/inventario_pagina.dart';
import '../modulos/clientes/clientes_pagina.dart';
import '../modulos/alquileres/alquileres_pagina.dart';
import '../modulos/caja/caja_pagina.dart';
import '../modulos/reportes/reportes_pagina.dart';
import '../modulos/pedidos/pagina_pedidos.dart';
import '../modulos/auth/login_pagina.dart'; // 👈 IMPORT LOGIN

Map<String, WidgetBuilder> construirRutas() {
  return {
    '/': (context) => LoginPagina(), // 👈 LOGIN como ruta inicial
    '/inicio': (context) => const InicioPagina(),
    '/inventario': (context) => const InventarioPagina(),
    '/clientes': (context) => const ClientesPagina(),
    '/alquileres': (context) => const AlquileresPagina(),
    '/caja': (context) => const CajaPagina(),
    '/reportes': (context) => const ReportesPagina(),
    '/pedidos': (context) => const PaginaPedidos(),
  };
}
