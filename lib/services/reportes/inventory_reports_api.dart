// lib/services/reportes/inventory_reports_api.dart
import 'dart:typed_data';

import '../core/api_client.dart';
import '../../models/inventory_report.dart';
import '../../models/inventory_report_filters.dart';

class InventoryReportsApi {
  const InventoryReportsApi();

  // Preview JSON
  Future<InventoryPreviewResponse> getInventario(
      InventoryReportFilters filters) async {
    final query = filters.toQuery(overrideFormat: 'json');
    final data = await api.get(
      '/reportes/inventario/',
      query: query,
    ) as Map<String, dynamic>;
    return InventoryPreviewResponse.fromJson(data);
  }

  // Descargar PDF / Excel según filters.formato
  Future<Uint8List> descargar(InventoryReportFilters filters) async {
    final query = filters.toQuery(); // usa formato del filtro
    final bytes = await api.getBytes(
      '/reportes/inventario/',
      query: query,
    );
    return bytes;
  }
}

const inventoryReportsApi = InventoryReportsApi();
