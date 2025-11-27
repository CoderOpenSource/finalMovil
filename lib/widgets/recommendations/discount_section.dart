// lib/widgets/recommendations/discount_section.dart
import 'package:flutter/material.dart';
import '../../models/product.dart';
import '../../services/catalog/products_api.dart';
import '../../models/paginated.dart';
import '../../screens/home/productos_screen.dart';
import '../../screens/home/home_shell.dart'; // 👈 usa los helpers públicos
import 'discount_products_strip.dart';

/// Sección completa:
///   - Header "Productos con descuento" + icono "Ver más" (si existen)
///   - Strip horizontal de productos con descuento
class DiscountSection extends StatefulWidget {
  final int maxItems;
  final int pageSize;
  final void Function(Product p)? onTapItem;

  const DiscountSection({
    super.key,
    this.maxItems = 8,
    this.pageSize = 24,
    this.onTapItem,
  });

  @override
  State<DiscountSection> createState() => _DiscountSectionState();
}

class _DiscountSectionState extends State<DiscountSection> {
  bool _checking = true;
  bool _hasAny = false;

  @override
  void initState() {
    super.initState();
    _checkAny();
  }

  bool _hasDiscount(Product p) {
    final d = p.precioConDescuento;
    return d != null && d > 0 && d < p.precioUnitario;
  }

  /// Carga solo una página pequeña para saber si existen descuentos;
  /// si tu backend soporta ?con_descuento=1, puedes usarlo aquí para optimizar.
  Future<void> _checkAny() async {
    setState(() => _checking = true);
    try {
      final Paginated<Product> resp = await productsApi.list(page: 1, pageSize: 12);
      final any = resp.results.any(_hasDiscount);
      if (!mounted) return;
      setState(() => _hasAny = any);
    } catch (_) {
      if (!mounted) return;
      setState(() => _hasAny = false); // en error, ocultamos el botón
    } finally {
      if (!mounted) return;
      setState(() => _checking = false);
    }
  }

  void _goToProducts(BuildContext context) {
    // Si estamos dentro de HomeShell, cambia de pestaña (1 = Productos)
    final shell = HomeShell.maybeOf(context);
    if (shell != null) {
      HomeShell.goToTab(context, 1);
      return;
    }
    // Fallback: navegación normal si no estamos dentro de HomeShell
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const ProductsScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header: título + "ver más" (solo si hay descuentos)
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Productos con descuento',
              style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700),
            ),
            if (!_checking && _hasAny)
              IconButton(
                icon: const Icon(Icons.chevron_right_rounded, color: Colors.white70),
                tooltip: 'Ver más',
                onPressed: () => _goToProducts(context),
              ),
          ],
        ),
        const SizedBox(height: 10),

        // Strip horizontal
        DiscountProductsStrip(
          maxItems: widget.maxItems,
          pageSize: widget.pageSize,
          onTap: widget.onTapItem,
        ),
      ],
    );
  }
}
