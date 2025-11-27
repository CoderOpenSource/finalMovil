// lib/services/reportes/active_users_reports_api.dart
import 'dart:typed_data';

import '../core/api_client.dart';
import '../../models/active_users_report.dart';
import '../../models/active_users_report_filters.dart';

class ActiveUsersReportsApi {
  const ActiveUsersReportsApi();

  Future<ActiveUsersPreviewResponse> getUsuariosActivos(
      ActiveUsersReportFilters filters) async {
    final query = filters.toQuery(overrideFormat: 'json');
    final data = await api.get(
      '/reportes/usuarios-activos/',
      query: query,
    ) as Map<String, dynamic>;
    return ActiveUsersPreviewResponse.fromJson(data);
  }

  Future<Uint8List> descargar(ActiveUsersReportFilters filters) async {
    final query = filters.toQuery(); // usa formato real
    final bytes = await api.getBytes(
      '/reportes/usuarios-activos/',
      query: query,
    );
    return bytes;
  }
}

const activeUsersReportsApi = ActiveUsersReportsApi();
