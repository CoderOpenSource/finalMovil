class SalesReportFilters {
  final String? fechaInicio;
  final String? fechaFin;

  final String? cliente;
  final String? tipoPago;
  final String? estadoVenta;

  final String? categoria;
  final String? subcategoria;
  final String? marca;
  final String? producto;

  /// 'json' | 'pdf' | 'excel'
  final String formato;
  final bool sortAsc;

  SalesReportFilters({
    this.fechaInicio,
    this.fechaFin,
    this.cliente,
    this.tipoPago,
    this.estadoVenta,
    this.categoria,
    this.subcategoria,
    this.marca,
    this.producto,
    this.sortAsc = false,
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
    add('cliente', cliente);
    add('tipo_pago', tipoPago);
    add('estado', estadoVenta);
    add('categoria', categoria);
    add('subcategoria', subcategoria);
    add('marca', marca);
    add('producto', producto);
    add('order', sortAsc ? 'asc' : 'desc');

    // lo que espera Django
    add('format', overrideFormat ?? formato);

    return q;
  }

  factory SalesReportFilters.fromJson(Map<String, dynamic> json) {
    String? _s(dynamic v) => v == null ? null : v.toString();

    final rawFormat = _s(json['formato'] ?? json['format']);

    return SalesReportFilters(
      fechaInicio: json['fecha_inicio'] as String?,
      fechaFin: json['fecha_fin'] as String?,
      cliente: _s(json['cliente']),
      tipoPago: _s(json['tipo_pago']),
      estadoVenta: json['estado'] as String?,
      categoria: _s(json['categoria']),
      subcategoria: _s(json['subcategoria']),
      marca: _s(json['marca']),
      producto: _s(json['producto']),
      sortAsc: (json['order']?.toString().toLowerCase() == 'asc'),
      formato: rawFormat, // se normaliza en el constructor
    );
  }
}
