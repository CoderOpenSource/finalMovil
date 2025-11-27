// lib/screens/home/checkout_success_screen.dart
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import './home_shell.dart'; // redirigir a HomeShell
import '../../services/ventas/cart_api.dart'; // VentaResult

class CheckoutSuccessScreen extends StatelessWidget {
  final VentaResult venta;
  const CheckoutSuccessScreen({super.key, required this.venta});

  String _formatMoney(double v) => 'Bs ${v.toStringAsFixed(2)}';

  double _asDouble(dynamic v) {
    if (v == null) return 0.0;
    if (v is num) return v.toDouble();
    return double.tryParse('$v') ?? 0.0;
  }

  int _asInt(dynamic v) {
    if (v == null) return 0;
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse('$v') ?? 0;
  }

  /// Suma el subtotal de la compra con los datos "congelados" del detalle:
  /// precio_unitario * cantidad
  double get _subtotal {
    double acc = 0;
    for (final d in venta.detalles) {
      final qty = _asInt(d['cantidad']);
      final unit = _asDouble(d['precio_unitario']);
      acc += unit * qty;
    }
    return acc;
  }

  /// Diferencia entre subtotal y total. Si es negativa (no debería), la clamp a 0.
  double get _descuento {
    final diff = _subtotal - (venta.total);
    return diff > 0 ? diff : 0.0;
  }

  Future<void> _openFactura(BuildContext context) async {
    final url = venta.factura?['archivo_pdf_url'] as String?;
    if (url == null || url.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No hay PDF disponible')));
      return;
    }
    final uri = Uri.parse(url);
    if (!await canLaunchUrl(uri)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No se pudo abrir el PDF')));
      return;
    }
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  void _goProductsAndClearStack(BuildContext context) {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const HomeShell()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    const surface = Color(0xFF0F172A);

    return PopScope(
      // Cualquier “atrás” del sistema → Productos (pestaña 1)
      canPop: false,
      onPopInvoked: (didPop) {
        if (!didPop) _goProductsAndClearStack(context);
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Compra realizada'),
          backgroundColor: const Color(0xFF0A0F1D),
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          automaticallyImplyLeading: false,
        ),
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment(0, -1),
              end: Alignment(0, 1),
              colors: [Color(0xFF0B1220), Color(0xFF0A0F1D)],
            ),
          ),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
            children: [
              // ======= Encabezado de éxito =======
              Card(
                color: surface.withOpacity(0.9),
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Icon(Icons.check_circle, color: Color(0xFF00FFA3), size: 52),
                      const SizedBox(height: 10),
                      const Text(
                        '¡Gracias por tu compra!',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Venta #${venta.id} • Estado: ${venta.estado}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white70),
                      ),
                      const SizedBox(height: 14),

                      // ======= Resumen de precios =======
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.04),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.white12),
                        ),
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          children: [
                            _kvRow('Subtotal', _formatMoney(_subtotal), color: Colors.white70),
                            if (_descuento > 0) ...[
                              const SizedBox(height: 6),
                              _kvRow('Descuento', '- ${_formatMoney(_descuento)}',
                                  color: const Color(0xFF00FFA3), isBold: true),
                            ],
                            const Divider(color: Colors.white12, height: 18),
                            _kvRow('Total pagado', _formatMoney(venta.total),
                                color: Colors.white, isBold: true, big: true),
                          ],
                        ),
                      ),

                      const SizedBox(height: 14),

                      // Botón ver factura
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () => _openFactura(context),
                          icon: const Icon(Icons.picture_as_pdf_outlined),
                          label: const Text('Ver factura (PDF)'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: Colors.black,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                        ),
                      ),

                      const SizedBox(height: 12),

                      // Botón seguir comprando (limpia el stack)
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () => _goProductsAndClearStack(context),
                          icon: const Icon(Icons.shopping_bag_outlined, color: Colors.white),
                          label: const Text('Seguir comprando', style: TextStyle(color: Colors.white)),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: Colors.white24),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                        ),
                      ),

                      const SizedBox(height: 8),
                      const Text(
                        'Te enviamos una copia de la factura al correo.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.white38, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // ======= Detalle de la compra =======
              if (venta.detalles.isNotEmpty)
                Card(
                  color: surface.withOpacity(0.9),
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Detalle de la compra',
                            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 10),
                        ...venta.detalles.map((d) {
                          final prod = d['producto'] ?? {};
                          final nombre = prod['nombre'] ?? 'Producto';
                          final cantidad = _asInt(d['cantidad']);
                          final unit = _asDouble(d['precio_unitario']);
                          final line = unit * cantidad;
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        nombre,
                                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'x$cantidad  •  ${_formatMoney(unit)} c/u',
                                        style: const TextStyle(color: Colors.white54, fontSize: 12),
                                      ),
                                    ],
                                  ),
                                ),
                                Text(_formatMoney(line), style: const TextStyle(color: Colors.white)),
                              ],
                            ),
                          );
                        }),
                        const Divider(color: Colors.white12, height: 18),
                        // Método de pago y referencia
                        if (venta.tipoPago != null || (venta.factura?['numero_factura'] != null))
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (venta.tipoPago != null)
                                Text(
                                  'Método de pago: ${venta.tipoPago?['nombre'] ?? '—'}',
                                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                                ),
                              if ((venta.factura?['numero_factura'] ?? '').toString().isNotEmpty)
                                Text(
                                  'Factura: ${venta.factura?['numero_factura']}',
                                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                                ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _kvRow(String k, String v, {Color? color, bool isBold = false, bool big = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          k,
          style: TextStyle(
            color: color ?? Colors.white70,
            fontWeight: isBold ? FontWeight.w800 : FontWeight.w600,
            fontSize: big ? 16 : 14,
          ),
        ),
        Text(
          v,
          style: TextStyle(
            color: color ?? Colors.white70,
            fontWeight: isBold ? FontWeight.w900 : FontWeight.w700,
            fontSize: big ? 16 : 14,
          ),
        ),
      ],
    );
  }
}
