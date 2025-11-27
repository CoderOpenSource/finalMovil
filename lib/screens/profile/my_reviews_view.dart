// lib/screens/profile/my_reviews_view.dart
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:sistema_creditos_app/models/product.dart';

import 'package:sistema_creditos_app/services/catalog/products_api.dart';
import 'package:sistema_creditos_app/screens/products/product_detail_screen.dart';
import 'package:sistema_creditos_app/services/core/api_client.dart'; // ApiException opcional

class MyReviewsView extends StatefulWidget {
  const MyReviewsView({super.key});

  @override
  State<MyReviewsView> createState() => _MyReviewsViewState();
}

class _MyReviewsViewState extends State<MyReviewsView> {
  List<ProductReview> _items = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  Future<void> _fetch() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      if (kDebugMode) debugPrint('[MyReviews] GET /valoraciones/mias/');
      final data = await productsApi.listMisValoraciones();
      if (!mounted) return;
      setState(() {
        _items = data;
      });

      if (kDebugMode) {
        for (final r in data) {
          debugPrint(
            '[MyReviews] id=${r.id} prodId=${r.productoId} '
            'producto=${r.productoNombre} rating=${r.rating} '
            'titulo=${r.titulo} fecha=${r.creadoEn}',
          );
        }
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _openProduct(ProductReview r) async {
    // Necesitamos el producto para ir al detalle
    try {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => const Center(child: CircularProgressIndicator()),
      );

      final p = await productsApi.retrieve(r.productoId);
      if (!mounted) return;
      Navigator.of(context).pop(); // cerrar loading

      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ProductDetailScreen(product: p),
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      Navigator.of(context).pop(); // cerrar loading si sigue abierto
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    } catch (e) {
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No se pudo abrir el producto: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    const bg = BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment(0, -1),
        end: Alignment(0, 1),
        colors: [Color(0xFF0B1220), Color(0xFF0A0F1D)],
      ),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mis reseñas'),
        backgroundColor: const Color(0xFF0A0F1D),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          tooltip: 'Volver',
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => Navigator.maybePop(context),
        ),
        actions: [
          IconButton(
            tooltip: 'Recargar',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _fetch,
          ),
        ],
      ),
      body: Container(
        decoration: bg,
        child: RefreshIndicator(
          onRefresh: _fetch,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            children: [
              if (_loading)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 32),
                    child: CircularProgressIndicator(),
                  ),
                )
              else if (_error != null)
                _errorView(_error!, onRetry: _fetch)
              else if (_items.isEmpty)
                _emptyState('Aún no has dejado reseñas.')
              else
                ..._items.map((r) => _reviewCard(r)).toList(),
            ],
          ),
        ),
      ),
    );
  }
  // ---------- CARD DE RESEÑA ----------
  Widget _reviewCard(ProductReview r) {
    final createdText = _fmt(r.creadoEn); // ahora recibe DateTime?

    return Card(
      color: const Color(0xF20F172A),
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Colors.white12),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _openProduct(r),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Cabecera: nombre de producto y rating
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      r.productoNombre ?? 'Producto #${r.productoId}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  _starsRow(r.rating),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                createdText,
                style: const TextStyle(
                  color: Colors.white54,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 10),

              if ((r.titulo ?? '').isNotEmpty) ...[
                Text(
                  r.titulo!,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
              ],

              if ((r.comentario ?? '').isNotEmpty)
                Text(
                  r.comentario!,
                  style: const TextStyle(
                    color: Colors.white70,
                    height: 1.3,
                  ),
                )
              else
                const Text(
                  'Sin comentario escrito.',
                  style: TextStyle(
                    color: Colors.white54,
                    fontStyle: FontStyle.italic,
                  ),
                ),

              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () => _openProduct(r),
                  icon: const Icon(Icons.open_in_new_rounded),
                  label: const Text('Ver producto'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------- Helpers UI ----------
  // ...

  String _fmt(DateTime? d) {
    if (d == null) return '—';
    String two(int n) => n.toString().padLeft(2, '0');
    return '${d.year}-${two(d.month)}-${two(d.day)} ${two(d.hour)}:${two(d.minute)}';
  }
}

  // ---------- Helpers UI ----------
  Widget _errorView(String msg, {VoidCallback? onRetry}) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, color: Colors.redAccent),
            const SizedBox(height: 8),
            Text(msg, textAlign: TextAlign.center),
            if (onRetry != null) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('Reintentar'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _emptyState(String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 48),
      child: Column(
        children: [
          const Icon(Icons.reviews_outlined, size: 64, color: Colors.white30),
          const SizedBox(height: 10),
          Text(text, style: const TextStyle(color: Colors.white70)),
        ],
      ),
    );
  }

  Widget _starsRow(int rating) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (i) {
        final filled = i < rating;
        return Icon(
          filled ? Icons.star : Icons.star_border,
          size: 18,
          color: filled ? const Color(0xFFFFC700) : Colors.white38,
        );
      }),
    );
  }

  String _fmt(String? iso) {
    if (iso == null || iso.isEmpty) return '—';
    try {
      final d = DateTime.parse(iso);
      String two(int n) => n.toString().padLeft(2, '0');
      return '${d.year}-${two(d.month)}-${two(d.day)} ${two(d.hour)}:${two(d.minute)}';
    } catch (_) {
      return iso;
    }
  }

