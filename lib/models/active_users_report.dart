// lib/models/active_users_report.dart

class ActiveUserRow {
  final int id;
  final String username;
  final String? nombre;
  final String? email;
  final String? rol;
  final bool activo;
  final String? ultimoLogin;
  final int? acciones;
  final String? ultimaAccion;
  final String? dispositivo;

  ActiveUserRow({
    required this.id,
    required this.username,
    required this.nombre,
    required this.email,
    required this.rol,
    required this.activo,
    required this.ultimoLogin,
    required this.acciones,
    required this.ultimaAccion,
    required this.dispositivo,
  });

  factory ActiveUserRow.fromJson(Map<String, dynamic> json) => ActiveUserRow(
        id: json['id'] ?? 0,
        username: json['username'] ?? '',
        nombre: json['nombre'],
        email: json['email'],
        rol: json['rol'],
        activo: json['activo'] ?? false,
        ultimoLogin: json['ultimo_login'],
        acciones: json['acciones'] == null
            ? null
            : (json['acciones'] as num?)?.toInt(),
        ultimaAccion: json['ultima_accion'],
        dispositivo: json['dispositivo'],
      );
}

class ActiveUsersSummary {
  final String modo;
  final int totalUsuarios;
  final bool rangoAplicado;
  final int? minAcciones;
  final String? dispositivo;

  ActiveUsersSummary({
    required this.modo,
    required this.totalUsuarios,
    required this.rangoAplicado,
    this.minAcciones,
    this.dispositivo,
  });

  factory ActiveUsersSummary.fromJson(Map<String, dynamic> json) =>
      ActiveUsersSummary(
        modo: json['modo'] ?? 'actividad',
        totalUsuarios: (json['total_usuarios'] ?? 0) as int,
        rangoAplicado: json['rango_aplicado'] ?? false,
        minAcciones: json['min_acciones'] == null
            ? null
            : (json['min_acciones'] as num?)?.toInt(),
        dispositivo: json['dispositivo'],
      );
}

class ActiveUsersPreviewResponse {
  final ActiveUsersSummary summary;
  final List<ActiveUserRow> results;
  final int count;

  ActiveUsersPreviewResponse({
    required this.summary,
    required this.results,
    required this.count,
  });

  factory ActiveUsersPreviewResponse.fromJson(Map<String, dynamic> json) {
    final summaryJson = (json['summary'] as Map<String, dynamic>? ?? {});
    final list = (json['results'] as List? ?? const [])
        .map((e) => ActiveUserRow.fromJson(e as Map<String, dynamic>))
        .toList();

    return ActiveUsersPreviewResponse(
      summary: ActiveUsersSummary.fromJson(summaryJson),
      results: list,
      count: (json['count'] ?? list.length) as int,
    );
  }
}
