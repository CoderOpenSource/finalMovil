import '../../models/offer.dart';
import '../../services/core/api_client.dart';

class PagedOffers {
  final List<Offer> items;
  final int count;
  final int page;
  final bool hasNext;
  final bool hasPrev;

  const PagedOffers({
    required this.items,
    required this.count,
    required this.page,
    required this.hasNext,
    required this.hasPrev,
  });
}

class PackagesApi {
  // ---------- Mapping ----------
  Offer _toOffer(Map<String, dynamic> p) {
    final id = (p['id'] as num).toInt();
    final name = (p['name'] ?? '') as String;
    final credits = (p['credits'] as num).toInt();
    final currency = (p['currency'] ?? 'BOB') as String;

    final finalPriceStr = (p['final_price'] ?? '0') as String;
    final priceFinal = double.tryParse(finalPriceStr) ?? 0.0;

    final effPctStr = (p['effective_discount_pct'] ?? '0') as String;
    final effPct = double.tryParse(effPctStr) ?? 0.0;

    double priceOriginal;
    if (effPct > 0 && effPct < 100) {
      final denom = 1 - (effPct / 100);
      priceOriginal = denom > 0 ? (priceFinal / denom) : priceFinal;
    } else {
      priceOriginal = priceFinal;
    }

    return Offer(
      id: id,
      name: name,
      credits: credits,
      currency: currency,
      priceOriginal: double.parse(priceOriginal.toStringAsFixed(2)),
      priceFinal: double.parse(priceFinal.toStringAsFixed(2)),
    );
  }

  // ---------- Página (DRF) ----------
  Future<PagedOffers> getOffersPage({
    bool? onlyVisible,
    String? level,             // 'BEGINNER' | 'INTERMEDIATE' | 'ADVANCED'
    int page = 1,
    int pageSize = 10,
    String? ordering,
  }) async {
    final q = <String, String>{
      if (onlyVisible != null) 'is_visible': onlyVisible ? 'true' : 'false',
      if (ordering != null && ordering.isNotEmpty) 'ordering': ordering,
      'page': '$page',
      'page_size': '$pageSize',
      if (level != null) 'level': level,           // o 'base_price__level', según tu filtro
      // if (level != null) 'base_price__level': level,
    };

    final data = await api.get('/comercial/packages', query: q);

    if (data is Map && data['results'] is List) {
      final raw = (data['results'] as List)
          .cast<Map>()
          .map((e) => e.cast<String, dynamic>())
          .toList();
      final items = raw.map(_toOffer).toList();
      final count = (data['count'] as num?)?.toInt() ?? items.length;
      final hasNext = data['next'] != null;
      final hasPrev = data['previous'] != null;
      return PagedOffers(items: items, count: count, page: page, hasNext: hasNext, hasPrev: hasPrev);
    }

    if (data is List) {
      final items = data.cast<Map>().map((e) => _toOffer(e.cast<String, dynamic>())).toList();
      return PagedOffers(items: items, count: items.length, page: 1, hasNext: false, hasPrev: false);
    }

    return const PagedOffers(items: [], count: 0, page: 1, hasNext: false, hasPrev: false);
  }

  // ---------- Descuentos (paginado interno hasta traer todo) ----------
  /// Trae **TODOS** los paquetes con descuento (>0) paginando internamente.
  /// - Úsalo así: `final items = await packagesApi.getDiscountedOffers(onlyVisible: true, level: null);`
  /// - `maxPages` evita loops infinitos si el backend tiene algo raro.
  Future<List<Offer>> getDiscountedOffers({
    bool? onlyVisible,
    String? level,
    int pageSize = 50,
    int maxPages = 20,
    String? ordering, // puedes pasar "-discount_pct" si tu backend lo soporta
  }) async {
    final all = <Offer>[];
    var page = 1;
    for (var i = 0; i < maxPages; i++) {
      final pg = await getOffersPage(
        onlyVisible: onlyVisible,
        level: level,
        page: page,
        pageSize: pageSize,
        ordering: ordering,
      );
      final filtered = pg.items.where((o) => o.discountPct > 0).toList();
      all.addAll(filtered);
      if (!pg.hasNext) break;
      page += 1;
    }
    return all;
  }

  // ---------- Versión paginada SOLO con descuento ----------
  Future<PagedOffers> getDiscountedPage({
    bool? onlyVisible,
    String? level,
    int page = 1,
    int pageSize = 10,
    String? ordering,
  }) async {
    final pg = await getOffersPage(
      onlyVisible: onlyVisible,
      level: level,
      page: page,
      pageSize: pageSize,
      ordering: ordering,
    );
    final filtered = pg.items.where((o) => o.discountPct > 0).toList();
    return PagedOffers(
      items: filtered,
      count: filtered.length,
      page: pg.page,
      hasNext: pg.hasNext,
      hasPrev: pg.hasPrev,
    );
  }
}

final packagesApi = PackagesApi();
