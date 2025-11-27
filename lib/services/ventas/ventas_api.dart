// lib/services/ventas/ventas_api.dart
import 'package:flutter/foundation.dart'; // kDebugMode, debugPrint
import '../core/api_client.dart';

double _asDouble(dynamic v) {
  if (v == null) return 0.0;
  if (v is num) return v.toDouble();
  if (v is String) return double.tryParse(v) ?? 0.0;
  return double.tryParse(v.toString()) ?? 0.0;
}

int _asInt(dynamic v) {
  if (v == null) return 0;
  if (v is int) return v;
  if (v is num) return v.toInt();
  if (v is String) return int.tryParse(v) ?? 0;
  return int.tryParse(v.toString()) ?? 0;
}

String _asString(dynamic v) => (v ?? '').toString();

DateTime? _asDate(dynamic v) {
  if (v == null) return null;
  try {
    return DateTime.parse(v.toString());
  } catch (_) {
    return null;
  }
}

/* ================== Modelos ================== */

class VentaDetalle {
  final int id;
  final Map<String, dynamic> producto;
  final int cantidad;
  final double precioUnitario;

  VentaDetalle({
    required this.id,
    required this.producto,
    required this.cantidad,
    required this.precioUnitario,
  });

  factory VentaDetalle.fromJson(Map<String, dynamic> j) => VentaDetalle(
        id: _asInt(j['id']),
        producto: (j['producto'] as Map<String, dynamic>)..removeWhere((k, v) => v == null),
        cantidad: _asInt(j['cantidad']),
        precioUnitario: _asDouble(j['precio_unitario']),
      );
}

class Venta {
  final int id;
  final String fechaVenta;
  final double total;

  // Pago
  final String estado; // pendiente | pagado | fallido
  final String? referenciaPago;

  // Tipo de pago / Factura
  final Map<String, dynamic>? tipoPago;
  final Map<String, dynamic>? factura;

  // Fulfillment
  final String fulfillmentStatus; // preparando | enviado | entregado | devuelto | cancelado
  final DateTime? envioFechaEnvio;
  final DateTime? envioFechaEntrega;
  final String? envioCourier;
  final String? envioTracking;

  // Detalles
  final List<VentaDetalle> detalles;

  Venta({
    required this.id,
    required this.fechaVenta,
    required this.total,
    required this.estado,
    required this.fulfillmentStatus,
    this.referenciaPago,
    this.tipoPago,
    this.factura,
    this.envioFechaEnvio,
    this.envioFechaEntrega,
    this.envioCourier,
    this.envioTracking,
    required this.detalles,
  });

  /// URL del PDF de la factura (archivo_pdf_url en el serializer de Django)
  String? get facturaPdfUrl {
    final v = factura?['archivo_pdf_url'];
    if (v == null) return null;
    final s = v.toString().trim();
    return s.isEmpty ? null : s;
  }

  factory Venta.fromJson(Map<String, dynamic> j) => Venta(
        id: _asInt(j['id']),
        fechaVenta: _asString(j['fecha_enta'] ?? j['fecha_venta']), // tolerante a typos
        total: _asDouble(j['total']),
        estado: _asString(j['estado']),
        referenciaPago: (j['referencia_pago'] as String?)?.trim().isEmpty == true
            ? null
            : j['referencia_pago'] as String?,
        tipoPago: j['tipo_pago'] as Map<String, dynamic>?,
        factura: j['factura'] as Map<String, dynamic>?,

        fulfillmentStatus: _asString(j['fulfillment_status']),
        envioFechaEnvio: _asDate(j['envio_fecha_envio']),
        envioFechaEntrega: _asDate(j['envio_fecha_entrega']),
        envioCourier: (j['envio_courier'] as String?)?.trim().isEmpty == true
            ? null
            : j['envio_courier'] as String?,
        envioTracking: (j['envio_tracking'] as String?)?.trim().isEmpty == true
            ? null
            : j['envio_tracking'] as String?,

        detalles: ((j['detalles'] as List?) ?? const [])
            .map((e) => VentaDetalle.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class PaginatedVentas {
  final int count;
  final String? next;
  final String? previous;
  final List<Venta> results;

  PaginatedVentas({
    required this.count,
    this.next,
    this.previous,
    required this.results,
  });

  /// Parser flexible: soporta
  ///  A) DRF: {count,next,previous,results}
  ///  B) Custom: {total_paginas,pagina_actual,total_registros,resultados}
  factory PaginatedVentas.fromJson(Map<String, dynamic> j) {
    if (j.containsKey('results')) {
      // Formato DRF clásico
      return PaginatedVentas(
        count: _asInt(j['count']),
        next: j['next'] as String?,
        previous: j['previous'] as String?,
        results: ((j['results'] as List?) ?? const [])
            .map((e) => Venta.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
    }

    // Formato custom
    final totalPaginas = _asInt(j['total_paginas']);
    final paginaActual = _asInt(j['pagina_actual']);
    final totalRegistros = _asInt(j['total_registros']);
    final resultados = ((j['resultados'] as List?) ?? const [])
        .map((e) => Venta.fromJson(e as Map<String, dynamic>))
        .toList();

    // Simulamos next/previous para conservar la semántica
    final String? next = (paginaActual < totalPaginas) ? 'more' : null;
    final String? prev = (paginaActual > 1) ? 'prev' : null;

    return PaginatedVentas(
      count: totalRegistros,
      next: next,
      previous: prev,
      results: resultados,
    );
  }
}

/* ================== API ================== */

class VentasApi {
  final ApiClient _api;
  VentasApi(this._api);

  /// GET /ventas/?page=&page_size=&filtro=&desde=&hasta=
  /// filtro: 'hoy' | 'ayer' | 'mes'
  /// rango: desde/hasta en 'YYYY-MM-DD'
  Future<PaginatedVentas> list({
    int page = 1,
    int pageSize = 20,
    String? filtro,
    String? desde,
    String? hasta,
  }) async {
    final query = <String, String>{
      'page': '$page',
      'page_size': '$pageSize',
      if (filtro != null && filtro.isNotEmpty) 'filtro': filtro,
      if (desde != null && desde.isNotEmpty) 'desde': desde,
      if (hasta != null && hasta.isNotEmpty) 'hasta': hasta,
    };

    if (kDebugMode) {
      debugPrint('[VentasApi.list] GET /ventas/ query=$query');
    }

    try {
      final data = await _api.get('/ventas/', query: query);
      if (kDebugMode) debugPrint('[VentasApi.list] raw=$data');

      final pag = PaginatedVentas.fromJson(data as Map<String, dynamic>);
      if (kDebugMode) {
        debugPrint('[VentasApi.list] count=${pag.count} results=${pag.results.length} next=${pag.next}');
        for (final v in pag.results) {
          debugPrint('  - venta#${v.id} total=${v.total} estado=${v.estado} '
              'fulfillment=${v.fulfillmentStatus} fecha=${v.fechaVenta}');
        }
      }
      return pag;
    } catch (e, st) {
      if (kDebugMode) {
        debugPrint('[VentasApi.list][ERROR] $e');
        debugPrint(st.toString());
      }
      rethrow;
    }
  }

  Future<Venta> retrieve(int id) async {
    if (kDebugMode) debugPrint('[VentasApi.retrieve] GET /ventas/$id/');
    try {
      final data = await _api.get('/ventas/$id/');
      if (kDebugMode) debugPrint('[VentasApi.retrieve] raw=$data');
      final v = Venta.fromJson(data as Map<String, dynamic>);
      if (kDebugMode) debugPrint('[VentasApi.retrieve] OK venta#${v.id} total=${v.total}');
      return v;
    } catch (e, st) {
      if (kDebugMode) {
        debugPrint('[VentasApi.retrieve][ERROR] $e');
        debugPrint(st.toString());
      }
      rethrow;
    }
  }

  Future<Venta> actualizarPago({
    required int id,
    required String estado, // 'pendiente' | 'pagado' | 'fallido'
    String? referenciaPago,
  }) async {
    final body = <String, dynamic>{
      'estado': estado,
      if (referenciaPago != null) 'referencia_pago': referenciaPago,
    };
    if (kDebugMode) debugPrint('[VentasApi.actualizarPago] POST /ventas/$id/actualizar-pago body=$body');
    try {
      final data = await _api.post('/ventas/$id/actualizar-pago/', body: body);
      if (kDebugMode) debugPrint('[VentasApi.actualizarPago] raw=$data');
      return Venta.fromJson(data as Map<String, dynamic>);
    } catch (e, st) {
      if (kDebugMode) {
        debugPrint('[VentasApi.actualizarPago][ERROR] $e');
        debugPrint(st.toString());
      }
      rethrow;
    }
  }

  Future<Venta> actualizarEnvio({
    required int id,
    required String fulfillmentStatus, // 'preparando'|'enviado'|'entregado'|'devuelto'|'cancelado'
    String? envioCourier,
    String? envioTracking,
  }) async {
    final body = <String, dynamic>{
      'fulfillment_status': fulfillmentStatus,
      if (envioCourier != null) 'envio_courier': envioCourier,
      if (envioTracking != null) 'envio_tracking': envioTracking,
    };
    if (kDebugMode) debugPrint('[VentasApi.actualizarEnvio] POST /ventas/$id/actualizar-envio body=$body');
    try {
      final data = await _api.post('/ventas/$id/actualizar-envio/', body: body);
      if (kDebugMode) debugPrint('[VentasApi.actualizarEnvio] raw=$data');
      return Venta.fromJson(data as Map<String, dynamic>);
    } catch (e, st) {
      if (kDebugMode) {
        debugPrint('[VentasApi.actualizarEnvio][ERROR] $e');
        debugPrint(st.toString());
      }
      rethrow;
    }
  }
}

final ventasApi = VentasApi(api);
