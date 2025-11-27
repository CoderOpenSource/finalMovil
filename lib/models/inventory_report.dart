// lib/models/inventory_report.dart

class StockRow {
  final int id;
  final String producto;
  final String categoria;
  final String subcategoria;
  final String marca;
  final int stock;
  final int puntoReorden;
  final double precio;
  final double valor;

  StockRow({
    required this.id,
    required this.producto,
    required this.categoria,
    required this.subcategoria,
    required this.marca,
    required this.stock,
    required this.puntoReorden,
    required this.precio,
    required this.valor,
  });

  factory StockRow.fromJson(Map<String, dynamic> json) => StockRow(
        id: json['id'] ?? 0,
        producto: json['producto'] ?? '',
        categoria: json['categoria'] ?? '',
        subcategoria: json['subcategoria'] ?? '',
        marca: json['marca'] ?? '',
        stock: (json['stock'] ?? 0) as int,
        puntoReorden: (json['punto_reorden'] ?? 0) as int,
        precio: (json['precio'] is num)
            ? (json['precio'] as num).toDouble()
            : double.tryParse(json['precio']?.toString() ?? '0') ?? 0.0,
        valor: (json['valor'] is num)
            ? (json['valor'] as num).toDouble()
            : double.tryParse(json['valor']?.toString() ?? '0') ?? 0.0,
      );
}

class MovimientoRow {
  final int id;
  final String? fecha;
  final String producto;
  final String categoria;
  final String subcategoria;
  final String marca;
  final String tipo; // 'entrada' | 'salida'
  final int cantidad;
  final String descripcion;

  MovimientoRow({
    required this.id,
    required this.fecha,
    required this.producto,
    required this.categoria,
    required this.subcategoria,
    required this.marca,
    required this.tipo,
    required this.cantidad,
    required this.descripcion,
  });

  factory MovimientoRow.fromJson(Map<String, dynamic> json) => MovimientoRow(
        id: json['id'] ?? 0,
        fecha: json['fecha'],
        producto: json['producto'] ?? '',
        categoria: json['categoria'] ?? '',
        subcategoria: json['subcategoria'] ?? '',
        marca: json['marca'] ?? '',
        tipo: json['tipo'] ?? '',
        cantidad: (json['cantidad'] ?? 0) as int,
        descripcion: json['descripcion'] ?? '',
      );
}

class InventorySummary {
  final int totalProductos;
  final int totalUnidades;
  final double valorInventario;
  final int totalMovimientos;
  final int totalEntradas;
  final int totalSalidas;

  InventorySummary({
    required this.totalProductos,
    required this.totalUnidades,
    required this.valorInventario,
    required this.totalMovimientos,
    required this.totalEntradas,
    required this.totalSalidas,
  });

  factory InventorySummary.fromJson(Map<String, dynamic> json) =>
      InventorySummary(
        totalProductos: (json['total_productos'] ?? 0) as int,
        totalUnidades: (json['total_unidades'] ?? 0) as int,
        valorInventario: (json['valor_inventario'] is num)
            ? (json['valor_inventario'] as num).toDouble()
            : double.tryParse(json['valor_inventario']?.toString() ?? '0') ??
                0.0,
        totalMovimientos: (json['total_movimientos'] ?? 0) as int,
        totalEntradas: (json['total_entradas'] ?? 0) as int,
        totalSalidas: (json['total_salidas'] ?? 0) as int,
      );
}

class InventoryPreviewResponse {
  final InventorySummary summary;
  final List<StockRow> stock;
  final List<MovimientoRow> movimientos;

  InventoryPreviewResponse({
    required this.summary,
    required this.stock,
    required this.movimientos,
  });

  factory InventoryPreviewResponse.fromJson(Map<String, dynamic> json) {
    final resumenJson = (json['resumen'] as Map<String, dynamic>? ?? {});
    final stockList = (json['stock'] as List? ?? const [])
        .map((e) => StockRow.fromJson(e as Map<String, dynamic>))
        .toList();
    final movList = (json['movimientos'] as List? ?? const [])
        .map((e) => MovimientoRow.fromJson(e as Map<String, dynamic>))
        .toList();

    return InventoryPreviewResponse(
      summary: InventorySummary.fromJson(resumenJson),
      stock: stockList,
      movimientos: movList,
    );
  }
}
