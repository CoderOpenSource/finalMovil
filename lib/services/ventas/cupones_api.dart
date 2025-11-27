// lib/services/ventas/cupones_api.dart
import 'package:flutter/foundation.dart';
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

String _asString(dynamic v) => v?.toString() ?? '';

/// ===============================
///   MODELOS
/// ===============================

/// Cupones elegibles (GET /cupones/mis/)
class EligibleCoupon {
  final int id;
  final String codigo;
  final String tipo;       // 'percent' | 'fixed' | 'shipping'
  final double? valor;     // puede venir null
  final String? fechaInicio; // ISO
  final String? fechaFin;    // ISO
  final bool activo;
  final String alcance;      // 'global' | 'allowlist'
  final bool requiereCanje;  // UX: si hay que canjear antes

  // Opcionales desde backend
  final String? descuentoEstimado;
  final String? totalEstimadoConCupon;
  final int? usosTotales;
  final int? usosDelUsuario;

  EligibleCoupon({
    required this.id,
    required this.codigo,
    required this.tipo,
    required this.valor,
    required this.fechaInicio,
    required this.fechaFin,
    required this.activo,
    required this.alcance,
    required this.requiereCanje,
    this.descuentoEstimado,
    this.totalEstimadoConCupon,
    this.usosTotales,
    this.usosDelUsuario,
  });

  factory EligibleCoupon.fromJson(Map<String, dynamic> j) {
    return EligibleCoupon(
      id: _asInt(j['id']),
      codigo: _asString(j['codigo']),
      tipo: _asString(j['tipo']),
      valor: j['valor'] == null ? null : _asDouble(j['valor']),
      fechaInicio: j['fecha_inicio'] as String?,
      fechaFin: j['fecha_fin'] as String?,
      activo: (j['activo'] ?? true) as bool,
      alcance: _asString(j['alcance']),
      requiereCanje: (j['requiere_canje'] ?? false) as bool,
      descuentoEstimado: j['descuento_estimado'] as String?,
      totalEstimadoConCupon: j['total_estimado_con_cupon'] as String?,
      usosTotales: j['usos_totales'] as int?,
      usosDelUsuario: j['usos_del_usuario'] as int?,
    );
  }
}

/// Cupón canjeado por el usuario (GET /cupones/mios/)
class UserCoupon {
  final int id;              // id de UserCupon
  final String codigo;       // cupon.codigo
  final String estado;       // disponible | usado | expirado
  final String creado;       // ISO
  final String? usadoEn;     // ISO o null
  final String? expiradoEn;  // ISO o null

  // Info del cupón
  final String tipo;         // 'percent' | 'fixed' | 'shipping'
  final double? valor;
  final String? fechaInicio; // ISO
  final String? fechaFin;    // ISO
  final bool activo;
  final String alcance;      // 'global' | 'allowlist'
  final bool requiereCanje;

  UserCoupon({
    required this.id,
    required this.codigo,
    required this.estado,
    required this.creado,
    this.usadoEn,
    this.expiradoEn,
    required this.tipo,
    required this.valor,
    required this.fechaInicio,
    required this.fechaFin,
    required this.activo,
    required this.alcance,
    required this.requiereCanje,
  });

  factory UserCoupon.fromJson(Map<String, dynamic> j) {
    // Soporta varias formas:
    // 1) { cupon_detalle: {...} }
    // 2) { cupon: {...} }
    // 3) { codigo, tipo, ... } plano
    Map<String, dynamic> c = const {};
    final cd = j['cupon_detalle'];
    final cu = j['cupon'];

    if (cd is Map) {
      c = cd.cast<String, dynamic>();
    } else if (cu is Map) {
      c = cu.cast<String, dynamic>();
    } else {
      c = {};
    }

    final String codigo =
        _asString(j['cupon_codigo'] ?? c['codigo'] ?? j['codigo']);
    final String tipo =
        _asString(c['tipo'] ?? j['tipo'] ?? '');
    final double? valor =
        (c['valor'] ?? j['valor']) == null ? null : _asDouble(c['valor'] ?? j['valor']);
    final String? fechaInicio =
        (c['fecha_inicio'] ?? j['fecha_inicio']) as String?;
    final String? fechaFin =
        (c['fecha_fin'] ?? j['fecha_fin']) as String?;
    final bool activo =
        ((c['activo'] ?? j['activo']) ?? true) as bool;
    final String alcance =
        _asString(c['alcance'] ?? j['alcance'] ?? '');
    final bool requiereCanje =
        ((c['requiere_canje'] ?? j['requiere_canje']) ?? false) as bool;

    return UserCoupon(
      id: _asInt(j['id']),
      codigo: codigo,
      estado: _asString(j['estado']),
      creado: _asString(j['creado']),
      usadoEn: j['usado_en'] as String?,
      expiradoEn: j['expirado_en'] as String?,
      tipo: tipo,
      valor: valor,
      fechaInicio: fechaInicio,
      fechaFin: fechaFin,
      activo: activo,
      alcance: alcance,
      requiereCanje: requiereCanje,
    );
  }
}

/// ===============================
///   API
/// ===============================

class CuponesApi {
  final ApiClient _api;
  CuponesApi(this._api);

  /// Log genérico de errores HTTP (status + body)
  void _logHttpError(String tag, Object e) {
    try {
      final err = e as dynamic;
      var status = err.statusCode ?? err.status;
      var bodyText = err.body ?? err.data ?? err.message;

      if (bodyText is List<int>) {
        bodyText = String.fromCharCodes(bodyText);
      }
      if (kDebugMode) {
        debugPrint('[$tag][ERROR] status=$status body=$bodyText error=$e');
      }
    } catch (_) {
      if (kDebugMode) {
        debugPrint('[$tag][ERROR] error=$e');
      }
    }
  }

  Future<List<EligibleCoupon>> fetchEligibleCoupons() async {
    try {
      final data = await _api.get('/cupones/mis/');
      if (kDebugMode) {
        debugPrint('[CuponesApi] /cupones/mis -> $data');
      }
      final list = (data as List?) ?? const [];
      return list
          .map((e) => EligibleCoupon.fromJson((e as Map).cast<String, dynamic>()))
          .toList();
    } catch (e) {
      _logHttpError('MIS_CUPONES', e);
      rethrow;
    }
  }

  /// POST /cupones/canjear/
  Future<UserCoupon> redeemCoupon(String code) async {
    try {
      final data = await _api.post(
        '/cupones/canjear/',
        body: {'codigo': code},
      );
      if (kDebugMode) {
        debugPrint('[CuponesApi] /cupones/canjear <- $data');
      }
      return UserCoupon.fromJson((data as Map).cast<String, dynamic>());
    } catch (e) {
      _logHttpError('CANJEAR', e);

      // Levantamos una Exception más legible para la UI
      try {
        final err = e as dynamic;
        final status = err.statusCode ?? err.status ?? 'desconocido';
        final body = err.body ?? err.data ?? err.message ?? '';
        throw Exception('HTTP $status: $body');
      } catch (_) {
        rethrow;
      }
    }
  }

  /// GET /cupones/mios/
  Future<List<UserCoupon>> fetchMyRedemptions({String estado = 'disponible'}) async {
    final query = <String, String>{};
    if (estado.isNotEmpty && estado != 'all') {
      query['estado'] = estado;
    }

    try {
      final data = await _api.get('/cupones/mios/', query: query);
      if (kDebugMode) {
        if (data is List && data.isNotEmpty) {
          debugPrint('[CuponesApi] /cupones/mios sample -> ${data.first}');
        } else {
          debugPrint('[CuponesApi] /cupones/mios -> $data');
        }
      }
      final list = (data as List?) ?? const [];
      return list
          .map((e) => UserCoupon.fromJson((e as Map).cast<String, dynamic>()))
          .toList();
    } catch (e) {
      _logHttpError('MIS_REDEMPTIONS', e);
      rethrow;
    }
  }
}

final cuponesApi = CuponesApi(api);
