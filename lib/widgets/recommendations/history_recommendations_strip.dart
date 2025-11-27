// lib/widgets/recommendations/history_recommendations_strip.dart
import 'package:flutter/material.dart';
import '../../models/product.dart';
import '../../services/recomendaciones/recomendaciones_api.dart';
import '../../screens/products/product_detail_screen.dart'; // 👈 import del detalle

class HistoryRecommendationsStrip extends StatefulWidget {
  final int maxItems;
  final void Function(Product p)? onTap; // si no pasas, navega al detalle

  const HistoryRecommendationsStrip({
    super.key,
    this.maxItems = 10,
    this.onTap,
  });

  @override
  State<HistoryRecommendationsStrip> createState() => _HistoryRecommendationsStripState();
}

class _HistoryRecommendationsStripState extends State<HistoryRecommendationsStrip> {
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
      final data = await recomendacionesApi.fetchHistorial();
      if (!mounted) return;
      setState(() {
        _items = (data.length > widget.maxItems) ? data.take(widget.maxItems).toList() : data;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  void _openDetail(Product p) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => ProductDetailScreen(product: p)),
    );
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
      return SizedBox(
        height: 120,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('No se pudieron cargar las recomendaciones',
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
        ),
      );
    }

    if (_items.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: Text(
          'Aún no tienes historial de compras. Realiza una compra para ver recomendaciones.',
          style: TextStyle(color: Colors.white70),
        ),
      );
    }

    return SizedBox(
      height: 210,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _items.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, i) {
          final p = _items[i];
          return _ProductMiniCard(
            product: p,
            onTap: () => (widget.onTap ?? _openDetail)(p), // 👈 por defecto navega al detalle
          );
        },
      ),
    );
  }
}

/* ---------- Mini Card basada en tu modelo Product ---------- */

class _ProductMiniCard extends StatelessWidget {
  final Product product;
  final VoidCallback? onTap;

  const _ProductMiniCard({required this.product, this.onTap});

  @override
  Widget build(BuildContext context) {
    final String? imageUrl = _firstImageUrl(product);
    final String name = product.nombre;
    final String priceLabel = _formatPrice(
      product.precioConDescuento ?? product.precioUnitario,
    );

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: 150,
        decoration: BoxDecoration(
          color: const Color(0xFF0F172A).withOpacity(0.9),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white10),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Imagen / placeholder (toma la PRIMERA imagen si existe)
            ClipRRect(
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(14),
                topRight: Radius.circular(14),
              ),
              child: SizedBox(
                height: 110,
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

            // Nombre y precio
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),

                  // Si trae descuento, muestra ambos (opcional). Aquí mostramos solo el vigente.
                  Text(
                    priceLabel,
                    style: const TextStyle(
                      color: Color(0xFF00FFA3),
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

  // --------- Helpers específicos de tu Product ---------

  /// Primera imagen válida del arreglo `imagenes`.
  String? _firstImageUrl(Product p) {
    if (p.imagenes.isEmpty) return null;
    try {
      final firstWithUrl = p.imagenes.firstWhere(
        (img) => (img.url != null && img.url!.trim().isNotEmpty),
        orElse: () => p.imagenes.first,
      );
      final url = firstWithUrl.url;
      return (url == null || url.trim().isEmpty) ? null : url;
    } catch (_) {
      return null;
    }
  }

  String _formatPrice(num value) {
    // Sencillo; si usas intl, cambia a NumberFormat.currency(locale: 'es_BO', symbol: 'Bs ')
    return 'Bs ${value.toStringAsFixed(2)}';
  }
}
