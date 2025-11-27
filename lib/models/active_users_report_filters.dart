// lib/models/active_users_report_filters.dart

class ActiveUsersReportFilters {
  final String? fechaInicio;
  final String? fechaFin;

  /// 'login' | 'actividad'
  final String modo;

  /// mínimo de acciones (solo para modo = 'actividad')
  final int? minAcciones;

  /// 'web' | 'móvil' | 'desktop' | 'api' | 'todos' | null
  final String? dispositivo;

  /// nombre del rol/grupo (ej: "Administrador", "Vendedor") o null
  final String? rol;

  /// si true, filtra Usuario.activo=True
  final bool activo;

  /// texto de búsqueda
  final String? q;

  /// 'acciones' | 'login' | 'nombre'
  final String? orden;

  /// 'json' | 'pdf' | 'excel'
  final String formato;

  ActiveUsersReportFilters({
    this.fechaInicio,
    this.fechaFin,
    this.modo = 'actividad',
    this.minAcciones = 1,
    this.dispositivo,
    this.rol,
    this.activo = false,
    this.q,
    this.orden,
    String? formato,
  }) : formato = (formato == null || formato.isEmpty)
            ? 'json'
            : _normalizeFormat(formato);

  static String _normalizeFormat(String f) {
    final v = f.toLowerCase();
    if (v == 'pdf') return 'pdf';
    if (v == 'excel' || v == 'xlsx' || v == 'planilla') return 'excel';
    return 'json';
  }

  Map<String, String> toQuery({String? overrideFormat}) {
    final qParams = <String, String>{};

    void add(String k, Object? v) {
      if (v == null) return;
      final s = v.toString().trim();
      if (s.isEmpty) return;
      qParams[k] = s;
    }

    add('fecha_inicio', fechaInicio);
    add('fecha_fin', fechaFin);
    add('modo', modo);

    if (modo == 'actividad') {
      if (minAcciones != null && minAcciones! > 0) {
        add('min_acciones', minAcciones);
      }
    }

    add('dispositivo', dispositivo);
    add('rol', rol);

    if (activo) {
      add('activo', 1);
    }

    add('q', q);
    add('orden', orden);

    add('format', overrideFormat ?? formato);

    return qParams;
  }

  factory ActiveUsersReportFilters.fromJson(Map<String, dynamic> json) {
    String? _s(dynamic v) => v == null ? null : v.toString();

    final rawFormat = _s(json['formato'] ?? json['format']);
    final rawModo = (_s(json['modo']) ?? 'actividad').toLowerCase();
    final modo = (rawModo == 'login') ? 'login' : 'actividad';

    int? _toInt(dynamic v) {
      if (v == null) return null;
      return int.tryParse(v.toString());
    }

    final bool activoFlag = (json['activo'] == true ||
        json['activo'] == 1 ||
        json['activo'] == '1');

    return ActiveUsersReportFilters(
      fechaInicio: json['fecha_inicio'] as String?,
      fechaFin: json['fecha_fin'] as String?,
      modo: modo,
      minAcciones: _toInt(json['min_acciones']),
      dispositivo: _s(json['dispositivo']),
      rol: _s(json['rol']),
      activo: activoFlag,
      q: _s(json['q']),
      orden: _s(json['orden']),
      formato: rawFormat,
    );
  }
}
