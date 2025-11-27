// lib/models/top_products_report.dart

class TopProductRow {
  final int productoId;
  final String producto;
  final String? categoria;
  final String? subcategoria;
  final String? marca;
  final int? stock;
  final int? puntoReorden;
  final double precioUnitario;
  final int totalVendido;
  final String? ultimaVenta;

  TopProductRow({
    required this.productoId,
    required this.producto,
    required this.categoria,
    required this.subcategoria,
    required this.marca,
    required this.stock,
    required this.puntoReorden,
    required this.precioUnitario,
    required this.totalVendido,
    required this.ultimaVenta,
  });

  factory TopProductRow.fromJson(Map<String, dynamic> json) {
    int? _int(dynamic v) =>
        v == null ? null : int.tryParse(v.toString());
    double _double(dynamic v) =>
        v == null ? 0.0 : double.tryParse(v.toString()) ?? 0.0;

    return TopProductRow(
      productoId: json['producto_id'] ?? 0,
      producto: json['producto'] ?? '',
      categoria: json['categoria'],
      subcategoria: json['subcategoria'],
      marca: json['marca'],
      stock: _int(json['stock']),
      puntoReorden: _int(json['punto_reorden']),
      precioUnitario: _double(json['precio_unitario']),
      totalVendido: _int(json['total_vendido']) ?? 0,
      ultimaVenta: json['ultima_venta'],
    );
  }
}
