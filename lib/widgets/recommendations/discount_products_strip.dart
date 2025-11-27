// lib/widgets/recommendations/discount_products_strip.dart
import 'package:flutter/material.dart';

import '../../models/product.dart';
import '../../models/paginated.dart';
import '../../services/catalog/products_api.dart';
import '../../screens/products/product_detail_screen.dart';

class DiscountProductsStrip extends StatefulWidget {
  final int maxItems;             // cuántos mostrar
  final int pageSize;             // tamaño de página para /productos/
  final void Function(Product p)? onTap;

  const DiscountProductsStrip({
    super.key,
    this.maxItems = 10,
    this.pageSize = 24,
    this.onTap,
  });

  @override
  State<DiscountProductsStrip> createState() => _DiscountProductsStripState();
}

class _DiscountProductsStripState extends State<DiscountProductsStrip> {
  bool _loading = true;
  String? _error;
  List<Product> _items = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  bool _hasDiscount(Product p) {
    final d = p.precioConDescuento;
    return d != null && d > 0 && d < p.precioUnitario;
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final List<Product> acc = [];
    int page = 1;

    try {
      while (acc.length < widget.maxItems) {
        final Paginated<Product> resp = await productsApi.list(
          page: page,
          pageSize: widget.pageSize,
          // sinStock: '0', // si quieres excluir sin stock desde backend
        );

        final filtered = resp.results.where(_hasDiscount);
        acc.addAll(filtered);

        if (resp.next == null || resp.results.isEmpty) break;
        page += 1;
      }

      if (!mounted) return;
      setState(() {
        _items = acc.take(widget.maxItems).toList();
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const SizedBox(
        height: 180,
        child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
      );
    }

    if (_error != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'No se pudieron cargar los productos con descuento',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Text(_error!, style: const TextStyle(color: Colors.white70)),
          const SizedBox(height: 10),
          FilledButton.icon(
            onPressed: _load,
            icon: const Icon(Icons.refresh),
            label: const Text('Reintentar'),
          ),
        ],
      );
    }

    if (_items.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: Text(
          'No hay productos con descuento por ahora.',
          style: TextStyle(color: Colors.white70),
        ),
      );
    }

    return SizedBox(
      height: 230,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _items.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, i) {
          final p = _items[i];

          void handleTap() {
            if (widget.onTap != null) {
              widget.onTap!(p);
            } else {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => ProductDetailScreen(product: p),
                ),
              );
            }
          }

          return _DiscountCard(
            product: p,
            onTap: handleTap,
          );
        },
      ),
    );
  }
}

/* ---------- Card con imagen + nombre + precio tachado + badge ---------- */

class _DiscountCard extends StatelessWidget {
  final Product product;
  final VoidCallback? onTap;

  const _DiscountCard({required this.product, this.onTap});

  @override
  Widget build(BuildContext context) {
    final imageUrl = _firstImageUrl(product);
    final hasDiscount = product.precioConDescuento != null &&
        product.precioConDescuento! > 0 &&
        product.precioConDescuento! < product.precioUnitario;

    final priceNow =
        hasDiscount ? product.precioConDescuento! : product.precioUnitario;
    final priceOld = product.precioUnitario;
    final pct = product.porcentajeDescuento;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: 155,
        decoration: BoxDecoration(
          color: const Color(0xFF0F172A).withOpacity(0.9),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white10),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Imagen + badge de descuento
            Stack(
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(14),
                    topRight: Radius.circular(14),
                  ),
                  child: SizedBox(
                    height: 120,
                    width: double.infinity,
                    child: (imageUrl != null && imageUrl.isNotEmpty)
                        ? Image.network(imageUrl, fit: BoxFit.cover)
                        : Container(
                            color: const Color(0xFF0B1220),
                            child: const Center(
                              child: Icon(
                                Icons.image_outlined,
                                color: Colors.white30,
                                size: 32,
                              ),
                            ),
                          ),
                  ),
                ),
                if (hasDiscount)
                  Positioned(
                    top: 8,
                    left: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFF4D9A),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        pct != null ? '-${pct.toStringAsFixed(0)}%' : 'Oferta',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
              ],
            ),

            // Nombre y precios
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.nombre,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  if (hasDiscount) ...[
                    Text(
                      _priceLabel(priceNow),
                      style: const TextStyle(
                        color: Color(0xFF00FFA3),
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _priceLabel(priceOld),
                      style: const TextStyle(
                        color: Colors.white54,
                        decoration: TextDecoration.lineThrough,
                      ),
                    ),
                  ] else
                    Text(
                      _priceLabel(priceNow),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String? _firstImageUrl(Product p) {
    if (p.imagenes.isEmpty) return null;
    final withUrl = p.imagenes.firstWhere(
      (img) => (img.url != null && img.url!.trim().isNotEmpty),
      orElse: () => p.imagenes.first,
    );
    final u = withUrl.url;
    return (u == null || u.trim().isEmpty) ? null : u;
  }

  String _priceLabel(num v) => 'Bs ${v.toStringAsFixed(2)}';
}
