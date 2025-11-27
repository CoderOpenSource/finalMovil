class ItemVenta {
  final String producto;
  final int cantidad;
  final String precioUnitario;

  ItemVenta({
    required this.producto,
    required this.cantidad,
    required this.precioUnitario,
  });

  factory ItemVenta.fromJson(Map<String, dynamic> json) => ItemVenta(
        producto: json['producto'] ?? '',
        cantidad: json['cantidad'] ?? 0,
        precioUnitario: json['precio_unitario'] ?? '0',
      );
}

class VentaRow {
  final int id;
  final String fechaVenta; // ISO string
  final String? cliente;
  final String? tipoPago;
  final String estado;
  final String total;
  final List<ItemVenta> items;

  VentaRow({
    required this.id,
    required this.fechaVenta,
    required this.cliente,
    required this.tipoPago,
    required this.estado,
    required this.total,
    required this.items,
  });

  factory VentaRow.fromJson(Map<String, dynamic> json) => VentaRow(
        id: json['id'] ?? 0,
        fechaVenta: json['fecha_venta'] ?? '',
        cliente: json['cliente'],
        tipoPago: json['tipo_pago'],
        estado: json['estado'] ?? '',
        total: json['total'] ?? '0',
        items: (json['items'] as List? ?? const [])
            .map((e) => ItemVenta.fromJson(e))
            .toList(),
      );
}
