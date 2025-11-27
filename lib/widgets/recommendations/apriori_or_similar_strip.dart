import 'package:flutter/material.dart';
import 'package:sistema_creditos_app/models/product.dart';
import 'package:sistema_creditos_app/screens/products/product_detail_screen.dart';
import '../../services/recomendaciones/recomendaciones_api.dart';

class AprioriOrSimilarStrip extends StatefulWidget {
  const AprioriOrSimilarStrip({
    super.key,
    required this.title,
    required this.seedProductNames,   // Apriori usa NOMBRES
    required this.fallbackProductoId, // Similares si Apriori vacío
    required this.excludeIds,
    this.maxItems = 10,
    this.onTap, // si no se pasa, navega por defecto a ProductDetailScreen
  });

  final String title;
  final List<String> seedProductNames;
  final int fallbackProductoId;
  final Set<int> excludeIds;
  final int maxItems;
  final void Function(Product p)? onTap;

  @override
  State<AprioriOrSimilarStrip> createState() => _AprioriOrSimilarStripState();
}

class _AprioriOrSimilarStripState extends State<AprioriOrSimilarStrip> {
  late Future<List<Product>> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  @override
  void didUpdateWidget(covariant AprioriOrSimilarStrip oldWidget) {
    super.didUpdateWidget(oldWidget);
    final seedsChanged = oldWidget.seedProductNames.join('|') != widget.seedProductNames.join('|');
    final baseChanged = oldWidget.fallbackProductoId != widget.fallbackProductoId;
    final exclChanged = oldWidget.excludeIds.length != widget.excludeIds.length;
    if (seedsChanged || baseChanged || exclChanged || oldWidget.maxItems != widget.maxItems) {
      setState(() {
        _future = _load();
      });
    }
  }

  Future<List<Product>> _load() async {
    // 1) Apriori
    final apriori = await recomendacionesApi.fetchAprioriByNames(widget.seedProductNames);
    final aClean = apriori
        .where((p) => !widget.excludeIds.contains(p.id))
        .take(widget.maxItems)
        .toList();
    if (aClean.isNotEmpty) return aClean;

    // 2) Fallback a Similares
    final similares = await recomendacionesApi.fetchSimilares(productoId: widget.fallbackProductoId);
    return similares
        .where((p) => !widget.excludeIds.contains(p.id))
        .take(widget.maxItems)
        .toList();
  }

  void _defaultNavigate(Product p) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => ProductDetailScreen(product: p)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Product>>(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const SizedBox(
            height: 150,
            child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
          );
        }
        final items = snap.data ?? const <Product>[];
        if (items.isEmpty) return const SizedBox.shrink();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.title,
              style: const TextStyle(
                color: Colors.white, fontWeight: FontWeight.w700, fontSize: 16,
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 160,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: items.length,
                separatorBuilder: (_, __) => const SizedBox(width: 12),
                itemBuilder: (_, i) {
                  final p = items[i];
                  final thumb = (p.imagenes.isNotEmpty ? p.imagenes.first.url : null);

                  return SizedBox(
                    width: 130,
                    child: InkWell(
                      onTap: () => (widget.onTap ?? _defaultNavigate)(p),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // thumb
                          Container(
                            height: 96, width: 130,
                            clipBehavior: Clip.antiAlias,
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.08),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.white24),
                            ),
                            child: thumb == null
                                ? const Icon(Icons.image_outlined, color: Colors.white54)
                                : Image.network(thumb, fit: BoxFit.cover),
                          ),
                          const SizedBox(height: 6),
                          // nombre
                          Text(
                            p.nombre,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                          ),
                          // precio
                          Text(
                            'Bs ${p.precioConDescuento?.toStringAsFixed(2) ?? p.precioUnitario.toStringAsFixed(2)}',
                            style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}
