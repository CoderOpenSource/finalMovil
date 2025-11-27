// lib/screens/profile/purchase_detail_modal.dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:sistema_creditos_app/services/ventas/ventas_api.dart';
import 'package:url_launcher/url_launcher.dart'; // 👈 NUEVO

/// Llama a esto para abrir el modal
Future<void> showPurchaseDetailModal(BuildContext context, Venta venta) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: const Color(0xFF0F172A),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
    ),
    builder: (_) => _PurchaseDetailSheet(venta: venta),
  );
}

class _PurchaseDetailSheet extends StatelessWidget {
  final Venta venta;
  const _PurchaseDetailSheet({required this.venta});

  String _money(double v) => 'Bs ${v.toStringAsFixed(2)}';

  Color _badgeColor(String s) {
    switch (s) {
      case 'pagado':
        return const Color(0xFF16A34A);
      case 'pendiente':
        return const Color(0xFFF59E0B);
      case 'fallido':
        return const Color(0xFFEF4444);
      default:
        return const Color(0xFF64748B);
    }
  }

  Color _fulfillmentColor(String s) {
    switch (s) {
      case 'preparando':
        return const Color(0xFF94A3B8);
      case 'enviado':
        return const Color(0xFF0284C7);
      case 'entregado':
        return const Color(0xFF22C55E);
      case 'devuelto':
        return const Color(0xFFEAB308);
      case 'cancelado':
        return const Color(0xFFEF4444);
      default:
        return const Color(0xFF64748B);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dfDate = DateFormat('dd/MM/yyyy HH:mm');
    final surface = const Color(0xFF0F172A);

    // 👇 función local para abrir la factura PDF
    Future<void> _openFacturaPdf() async {
      final urlStr = venta.facturaPdfUrl;
      if (urlStr == null || urlStr.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No hay factura disponible para esta compra.')),
        );
        return;
      }

      // Si backend retorna ruta relativa (/media/...), completamos con dominio
      final uri = Uri.parse(
        urlStr.startsWith('http')
            ? urlStr
            : 'https://smartsales.lat$urlStr', // usa http:// si aún no tienes SSL
      );

      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No se pudo abrir la factura PDF.')),
        );
      }
    }

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.85,
          minChildSize: 0.5,
          maxChildSize: 0.95,
          builder: (_, controller) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 8),
                Container(
                  height: 5,
                  width: 46,
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                const SizedBox(height: 10),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      const Icon(Icons.receipt_long_outlined),
                      const SizedBox(width: 8),
                      Text(
                        'Pedido #${venta.id}',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        tooltip: 'Cerrar',
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: ListView(
                    controller: controller,
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    children: [
                      // Cabecera estados
                      Card(
                        color: surface.withOpacity(0.95),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  _chip(
                                    text: venta.estado.toUpperCase(),
                                    color: _badgeColor(venta.estado),
                                  ),
                                  _chip(
                                    text: venta.fulfillmentStatus.toUpperCase(),
                                    color: _fulfillmentColor(venta.fulfillmentStatus),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Text('Fecha de compra: ${venta.fechaVenta}'),
                              if (venta.envioFechaEnvio != null)
                                Text('📦 Enviado: ${dfDate.format(venta.envioFechaEnvio!)}'),
                              if (venta.envioFechaEntrega != null)
                                Text('✅ Entregado: ${dfDate.format(venta.envioFechaEntrega!)}'),
                              if ((venta.envioCourier?.isNotEmpty ?? false) ||
                                  (venta.envioTracking?.isNotEmpty ?? false))
                                Padding(
                                  padding: const EdgeInsets.only(top: 6),
                                  child: Text(
                                    'Courier: ${venta.envioCourier ?? '-'}  |  Tracking: ${venta.envioTracking ?? '-'}',
                                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 12),

                      // Productos
                      const Text(
                        'Productos',
                        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                      ),
                      const SizedBox(height: 8),
                      ...venta.detalles.map((d) {
                        final nombre = (d.producto['nombre'] ?? '').toString();
                        final cant = d.cantidad;
                        final unit = d.precioUnitario;
                        final line = unit * cant;
                        return Card(
                          color: surface.withOpacity(0.95),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: ListTile(
                            title: Text(
                              nombre.isEmpty ? 'Producto #${d.id}' : nombre,
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                            subtitle: Text('x$cant  ·  Unit: ${_money(unit)}'),
                            trailing: Text(
                              _money(line),
                              style: const TextStyle(fontWeight: FontWeight.w900),
                            ),
                          ),
                        );
                      }).toList(),

                      const SizedBox(height: 12),

                      // Resumen
                      Card(
                        color: surface.withOpacity(0.95),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Resumen',
                                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                              ),
                              const SizedBox(height: 8),
                              _row('Total', _money(venta.total)),
                              const SizedBox(height: 6),
                              _row(
                                'Tipo de pago',
                                (venta.tipoPago?['nombre'] ?? '—').toString(),
                              ),
                              if ((venta.referenciaPago ?? '').isNotEmpty) ...[
                                const SizedBox(height: 6),
                                _row('Referencia', venta.referenciaPago!),
                              ],
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 12),

                      // 👇 Botón para descargar factura (solo si existe URL)
                      if (venta.facturaPdfUrl != null)
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed: _openFacturaPdf,
                            icon: const Icon(Icons.picture_as_pdf_outlined),
                            label: const Text('Descargar factura en PDF'),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _row(String a, String b) {
    return Row(
      children: [
        Expanded(child: Text(a, style: const TextStyle(color: Colors.white70))),
        const SizedBox(width: 8),
        Text(b, style: const TextStyle(fontWeight: FontWeight.w800)),
      ],
    );
  }

  Widget _chip({required String text, required Color color}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.18),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withOpacity(0.35)),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color: color,
        ),
      ),
    );
  }
}
