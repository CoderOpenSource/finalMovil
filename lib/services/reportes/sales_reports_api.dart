import 'dart:typed_data';

import '../core/api_client.dart';
import '../../models/sales_report.dart';
import '../../models/sales_report_filters.dart';

class SalesReportsApi {
  const SalesReportsApi();

  /// SOLO preview (JSON)
  Future<List<VentaRow>> ventasPorFecha(SalesReportFilters filters) async {
    final query = filters.toQuery(overrideFormat: 'json'); // forzamos json
    final data = await api.get('/reportes/ventas-por-fecha/', query: query);
    final list = (data['results'] as List?) ?? const [];
    return list
        .map((e) => VentaRow.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// DESCARGA PDF o EXCEL según filters.formato
  Future<Uint8List> descargarReporte(SalesReportFilters filters) async {
    final query = filters.toQuery(); // aquí sí usamos el formato real
    // Este método tiene que devolver bytes crudos (como responseType: 'blob' en Angular)
    final bytes = await api.getBytes(
      '/reportes/ventas-por-fecha/',
      query: query,
    );
    return bytes;
  }
}

const salesReportsApi = SalesReportsApi();
