// lib/services/recomendaciones/recomendaciones_api.dart
import 'dart:async';
import 'package:flutter/foundation.dart';
import '../core/api_client.dart';
import '../../models/product.dart';

class RecomendacionesApi {
  final ApiClient _api;
  RecomendacionesApi(this._api);

  /// 🔁 Convierte una lista dinámica JSON a List<Product>.
  List<Product> _toProducts(dynamic data) {
    final list = (data as List?) ?? const [];
    return list
        .map((e) => Product.fromJson((e as Map).cast<String, dynamic>()))
        .toList();
  }

  /// 🧠 Recomendaciones basadas en historial del usuario autenticado.
  /// GET /api/recomendaciones/historial/
  Future<List<Product>> fetchHistorial() async {
    try {
      final data = await _api.get('/recomendaciones/historial/');
      if (kDebugMode) debugPrint('[RecsApi] /api/recomendaciones/historial -> $data');
      return _toProducts(data);
    } on ApiException catch (e) {
      if (kDebugMode) {
        debugPrint('[RecsApi] ❌ historial status=${e.status} body=${e.data}');
      }
      rethrow;
    }
  }

  /// 🧩 Apriori (co-ocurrencia) con nombres de productos.
  /// GET /api/recomendaciones/apriori/?productos=Pan,Leche
  Future<List<Product>> fetchAprioriByNames(List<String> nombres) async {
    final clean = nombres.map((s) => s.trim()).where((s) => s.isNotEmpty).toList();
    if (clean.isEmpty) return <Product>[];

    final query = {'productos': clean.join(',')};

    try {
      final data = await _api.get('/recomendaciones/apriori/', query: query);
      if (kDebugMode) debugPrint('[RecsApi] /api/recomendaciones/apriori -> $data');
      return _toProducts(data);
    } on ApiException catch (e) {
      if (kDebugMode) {
        debugPrint('[RecsApi] ❌ apriori status=${e.status} body=${e.data}');
      }
      rethrow;
    }
  }

  /// 🧪 Similares (content-based) para un producto.
  /// GET /api/recomendaciones/similares/<id>/
  Future<List<Product>> fetchSimilares({required int productoId}) async {
    final path = '/recomendaciones/similares/$productoId/';
    try {
      final data = await _api.get(path);
      if (kDebugMode) debugPrint('[RecsApi] $path -> $data');
      return _toProducts(data);
    } on ApiException catch (e) {
      if (kDebugMode) {
        debugPrint('[RecsApi] ❌ similares status=${e.status} body=${e.data}');
      }
      // Suaviza la UI si no elegible/no existe
      if (e.status == 400 || e.status == 404) return <Product>[];
      rethrow;
    }
  }
}

// Instancia lista (igual que con cartApi)
final recomendacionesApi = RecomendacionesApi(api);
