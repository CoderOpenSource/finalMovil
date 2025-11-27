// lib/models/inventory_report_filters.dart
class InventoryReportFilters {
  final String? fechaInicio;    // 'YYYY-MM-DD' o ISO
  final String? fechaFin;

  final String? categoria;      // nombre o id (cuando luego cambies el back)
  final String? subcategoria;   // idem
  final String? marca;          // idem
  final String? producto;       // nombre o código

  /// 'entrada' | 'salida' | null
  final String? tipo;

  /// true => solo productos bajo punto de reorden
  final bool bajoMinimo;

  /// 'json' | 'pdf' | 'excel'
  final String formato;

  /// true => order=asc, false => order=desc
  final bool sortAsc;

  InventoryReportFilters({
    this.fechaInicio,
    this.fechaFin,
    this.categoria,
    this.subcategoria,
    this.marca,
    this.producto,
    this.tipo,
    this.bajoMinimo = false,
    this.sortAsc = false,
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
    add('producto', producto);

    add('tipo', tipo); // 'entrada' | 'salida'

    if (bajoMinimo) {
      add('bajo_minimo', 1);
    }

    add('order', sortAsc ? 'asc' : 'desc');

    // lo que espera el endpoint de Django
    add('format', overrideFormat ?? formato);

    return q;
  }

  factory InventoryReportFilters.fromJson(Map<String, dynamic> json) {
    String? _s(dynamic v) => v == null ? null : v.toString();

    final rawFormat = _s(json['formato'] ?? json['format']);

    final bajoMinimoParsed = json['bajo_minimo'];
    final bool bajoMinimo = (bajoMinimoParsed == true ||
        bajoMinimoParsed == 1 ||
        bajoMinimoParsed == '1');

    return InventoryReportFilters(
      fechaInicio: json['fecha_inicio'] as String?,
      fechaFin: json['fecha_fin'] as String?,
      categoria: _s(json['categoria']),
      subcategoria: _s(json['subcategoria']),
      marca: _s(json['marca']),
      producto: _s(json['producto']),
      tipo: _s(json['tipo']),
      bajoMinimo: bajoMinimo,
      sortAsc: (json['order']?.toString().toLowerCase() == 'asc'),
      formato: rawFormat,
    );
  }
}
