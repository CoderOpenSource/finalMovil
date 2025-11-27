// lib/services/notificaciones/notificaciones_api.dart
import 'package:flutter/foundation.dart'; // kDebugMode, debugPrint
import '../core/api_client.dart';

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

class NotificacionItem {
  final int id;
  final String titulo;
  final String mensaje;
  final bool leido;
  final DateTime? fechaCreacion;

  NotificacionItem({
    required this.id,
    required this.titulo,
    required this.mensaje,
    required this.leido,
    this.fechaCreacion,
  });

  factory NotificacionItem.fromJson(Map<String, dynamic> j) => NotificacionItem(
        id: _asInt(j['id']),
        titulo: _asString(j['titulo']),
        mensaje: _asString(j['mensaje']),
        leido: (j['leido'] as bool?) ?? false,
        fechaCreacion: _asDate(j['fecha_creacion']),
      );
}

class PaginatedNotificaciones {
  final int count;
  final String? next;
  final String? previous;
  final List<NotificacionItem> results;

  PaginatedNotificaciones({
    required this.count,
    this.next,
    this.previous,
    required this.results,
  });

  /// Parser flexible:
  ///  A) DRF: {count,next,previous,results}
  ///  B) Custom: {total_paginas,pagina_actual,total_registros,resultados}
  factory PaginatedNotificaciones.fromJson(Map<String, dynamic> j) {
    if (j.containsKey('results')) {
      return PaginatedNotificaciones(
        count: _asInt(j['count']),
        next: j['next'] as String?,
        previous: j['previous'] as String?,
        results: ((j['results'] as List?) ?? const [])
            .map((e) => NotificacionItem.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
    }

    // Formato custom
    final totalPaginas = _asInt(j['total_paginas']);
    final paginaActual = _asInt(j['pagina_actual']);
    final totalRegistros = _asInt(j['total_registros']);
    final resultados = ((j['resultados'] as List?) ?? const [])
        .map((e) => NotificacionItem.fromJson(e as Map<String, dynamic>))
        .toList();

    final String? next = (paginaActual < totalPaginas) ? 'more' : null;
    final String? prev = (paginaActual > 1) ? 'prev' : null;

    return PaginatedNotificaciones(
      count: totalRegistros,
      next: next,
      previous: prev,
      results: resultados,
    );
  }
}

/* ================== API ================== */

class NotificacionesApi {
  final ApiClient _api;
  NotificacionesApi(this._api);

  /// GET /notificaciones/mis-notificaciones/?page=&page_size=&filtro=&desde=&hasta=
  /// filtro: 'hoy' | 'ayer' | 'mes'
  /// rango: desde/hasta en 'YYYY-MM-DD'
  ///
  /// *El backend ya marca como leídas las no leídas al listar.*
  Future<PaginatedNotificaciones> list({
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
      debugPrint('[NotificacionesApi.list] GET /notificaciones/mis-notificaciones/ query=$query');
    }

    try {
      final data = await _api.get('/notificaciones/mis-notificaciones/', query: query);
      if (kDebugMode) debugPrint('[NotificacionesApi.list] raw=$data');

      final pag = PaginatedNotificaciones.fromJson(data as Map<String, dynamic>);
      if (kDebugMode) {
        debugPrint('[NotificacionesApi.list] count=${pag.count} results=${pag.results.length} next=${pag.next}');
        for (final n in pag.results) {
          debugPrint('  - notif#${n.id} "${n.titulo}" leido=${n.leido} fecha=${n.fechaCreacion}');
        }
      }
      return pag;
    } catch (e, st) {
      if (kDebugMode) {
        debugPrint('[NotificacionesApi.list][ERROR] $e');
        debugPrint(st.toString());
      }
      rethrow;
    }
  }

  // Si más adelante quieres reportar pago fallido desde el app:
  // Future<void> reportPaymentFailed({...}) => _api.post('/notificaciones/notificaciones/pago-fallido/', body: {...});
}

final notificacionesApi = NotificacionesApi(api);
