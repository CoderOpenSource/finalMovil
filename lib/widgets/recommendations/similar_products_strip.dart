// lib/widgets/recommendations/similar_products_strip.dart
import 'package:flutter/material.dart';
import '../../models/product.dart';
import '../../services/recomendaciones/recomendaciones_api.dart';

/// Muestra productos similares a un producto objetivo.
/// - productoId: ID del producto base para calcular similitud
/// - excludeIds: opcional; IDs a excluir del render (ej. productos del carrito)
/// - onTap: callback al tocar un producto (navegar a PDP, etc.)
/// - title: título arriba del strip
///
/// Nota: El backend devuelve hasta 5 elementos fijo (no se envía top/limit).
class SimilarProductsStrip extends StatefulWidget {
  final int productoId;
  final Set<int>? excludeIds;
  final void Function(Product p)? onTap;
  final String? title;

  const SimilarProductsStrip({
    super.key,
    required this.productoId,
    this.excludeIds,
    this.onTap,
    this.title,
  });

  @override
  State<SimilarProductsStrip> createState() => _SimilarProductsStripState();
}

class _SimilarProductsStripState extends State<SimilarProductsStrip> {
  bool _loading = true;
  String? _error;
  List<Product> _items = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      // ✅ backend ya fija 5, no enviamos top/limit
      final data = await recomendacionesApi.fetchSimilares(
        productoId: widget.productoId,
      );
      final excluded = widget.excludeIds ?? const <int>{};
      final filtered = data.where((p) => !excluded.contains(p.id)).toList();
      if (!mounted) return;
      setState(() => _items = filtered);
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
    final children = <Widget>[];

    if (widget.title != null) {
      children.addAll([
        Text(
          widget.title!,
          style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 10),
      ]);
    }

    if (_loading) {
      children.add(const SizedBox(
        height: 180,
        child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
      ));
    } else if (_error != null) {
      children.add(Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('No se pudieron cargar los productos similares',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Text(_error!, style: const TextStyle(color: Colors.white70)),
          const SizedBox(height: 10),
          FilledButton.icon(
            onPressed: _load,
            icon: const Icon(Icons.refresh),
            label: const Text('Reintentar'),
          ),
        ],
      ));
    } else if (_items.isEmpty) {
      children.add(const Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: Text('No hay recomendaciones similares por ahora.',
            style: TextStyle(color: Colors.white70)),
      ));
    } else {
      children.add(SizedBox(
        height: 230,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: _items.length,
          separatorBuilder: (_, __) => const SizedBox(width: 12),
          itemBuilder: (context, i) {
            final p = _items[i];
            return _ProductMiniCard(
              product: p,
              onTap: () => widget.onTap?.call(p),
            );
          },
        ),
      ));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    );
  }
}

/* ---------- Card mini reutilizable ---------- */

class _ProductMiniCard extends StatelessWidget {
  final Product product;
  final VoidCallback? onTap;

  const _ProductMiniCard({required this.product, this.onTap});

  @override
  Widget build(BuildContext context) {
    final String? imageUrl = _firstImageUrl(product);
    final String name = product.nombre;

    final bool hasDiscount = product.precioConDescuento != null &&
        product.precioConDescuento! > 0 &&
        product.precioConDescuento! < product.precioUnitario;

    final double priceNow = hasDiscount ? product.precioConDescuento! : product.precioUnitario;
    final double priceOld = product.precioUnitario;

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
            // Imagen + badge si hay descuento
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
                              child: Icon(Icons.image_outlined, color: Colors.white30, size: 32),
                            ),
                          ),
                  ),
                ),
                if (hasDiscount)
                  Positioned(
                    top: 8,
                    left: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFF4D9A),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        _pct(product),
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
            // Nombre + precio(s)
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  if (hasDiscount) ...[
                    Text(
                      _price(priceNow),
                      style: const TextStyle(
                        color: Color(0xFF00FFA3),
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _price(priceOld),
                      style: const TextStyle(
                        color: Colors.white54,
                        decoration: TextDecoration.lineThrough,
                      ),
                    ),
                  ] else
                    Text(
                      _price(priceNow),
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

  static String? _firstImageUrl(Product p) {
    if (p.imagenes.isEmpty) return null;
    final withUrl = p.imagenes.firstWhere(
      (img) => (img.url != null && img.url!.trim().isNotEmpty),
      orElse: () => p.imagenes.first,
    );
    final u = withUrl.url;
    return (u == null || u.trim().isEmpty) ? null : u;
  }

  static String _price(num v) => 'Bs ${v.toStringAsFixed(2)}';

  static String _pct(Product p) {
    final d = p.porcentajeDescuento;
    if (d == null || d <= 0) return 'Oferta';
    return '-${d.toStringAsFixed(d >= 10 ? 0 : 1)}%';
  }
}
