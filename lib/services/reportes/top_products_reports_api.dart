// lib/services/reportes/top_products_reports_api.dart
import 'dart:typed_data';

import '../core/api_client.dart';
import '../../models/top_products_report.dart';
import '../../models/top_products_report_filters.dart';

class TopProductsReportsApi {
  const TopProductsReportsApi();

  // Preview JSON
  Future<List<TopProductRow>> productosMasVendidos(
      TopProductsReportFilters filters) async {
    final query = filters.toQuery(overrideFormat: 'json');
    final data = await api.get('/reportes/productos-mas-vendidos/', query: query);
    final list = (data['results'] as List?) ?? const [];
    return list
        .map((e) => TopProductRow.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  // Descargar PDF / Excel
  Future<Uint8List> descargarReporte(TopProductsReportFilters filters) async {
    final query = filters.toQuery(); // usa formato real
    final bytes = await api.getBytes(
      '/reportes/productos-mas-vendidos/',
      query: query,
    );
    return bytes;
  }
}

const topProductsReportsApi = TopProductsReportsApi();
