// lib/models/top_products_report_filters.dart

class TopProductsReportFilters {
  final String? fechaInicio;
  final String? fechaFin;

  final String? categoria;     // id o nombre (según cómo lo manejes en el back)
  final String? subcategoria;
  final String? marca;

  final int? limit;

  /// 'json' | 'pdf' | 'excel'
  final String formato;

  TopProductsReportFilters({
    this.fechaInicio,
    this.fechaFin,
    this.categoria,
    this.subcategoria,
    this.marca,
    this.limit,
    String? formato,
  }) : formato = (formato == null || formato.isEmpty)
            ? 'json'
            : _normalizeFormat(formato);

  static String _normalizeFormat(String f) {
    final v = f.toLowerCase();
    if (v == 'pdf') return 'pdf';
    if (v == 'excel' || v == 'xlsx') return 'excel';
    return 'json';
  }

  Map<String, String> toQuery({String? overrideFormat}) {
    final q = <String, String>{};

    void add(String k, Object? v) {
      if (v == null) return;
      final s = v.toString().trim();
      if (s.isEmpty) return;
      q[k] = s;
    }

    add('fecha_inicio', fechaInicio);
    add('fecha_fin', fechaFin);
    add('categoria', categoria);
    add('subcategoria', subcategoria);
    add('marca', marca);
    if (limit != null && limit! > 0) add('limit', limit!);

    add('format', overrideFormat ?? formato);

    return q;
  }

  factory TopProductsReportFilters.fromJson(Map<String, dynamic> json) {
    String? _s(dynamic v) => v == null ? null : v.toString();
    int? _toInt(dynamic v) =>
        v == null ? null : int.tryParse(v.toString());

    final rawFormat = _s(json['formato'] ?? json['format']);

    return TopProductsReportFilters(
      fechaInicio: json['fecha_inicio'] as String?,
      fechaFin: json['fecha_fin'] as String?,
      categoria: _s(json['categoria']),
      subcategoria: _s(json['subcategoria']),
      marca: _s(json['marca']),
      limit: _toInt(json['limit']),
      formato: rawFormat,
    );
  }
}
