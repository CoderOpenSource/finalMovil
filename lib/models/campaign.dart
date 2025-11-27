// lib/models/campaign.dart
class Campaign {
  final int id;
  final String nombre;
  final String descripcion;
  final DateTime fechaInicio;
  final DateTime fechaFin;
  final bool activa;

  Campaign({
    required this.id,
    required this.nombre,
    required this.descripcion,
    required this.fechaInicio,
    required this.fechaFin,
    required this.activa,
  });

  factory Campaign.fromJson(Map<String, dynamic> json) {
    return Campaign(
      id: json['id'] as int,
      nombre: (json['nombre'] ?? '') as String,
      descripcion: (json['descripcion'] ?? '') as String,
      fechaInicio: DateTime.parse(json['fecha_inicio'] as String),
      fechaFin: DateTime.parse(json['fecha_fin'] as String),
      activa: json['activa'] == true ||
          json['activa'] == 1 ||
          json['activa'] == 'true',
    );
  }

  /// Vigente = activa y dentro del rango de fechas
  bool get vigenteAhora {
    if (!activa) return false;
    final now = DateTime.now();
    return !fechaInicio.isAfter(now) && !fechaFin.isBefore(now);
  }
}
