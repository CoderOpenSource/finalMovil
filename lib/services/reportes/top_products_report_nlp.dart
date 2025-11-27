// lib/services/reportes/top_products_report_nlp.dart
import 'dart:convert';

import '../../models/top_products_report_filters.dart';
import '../ai/openai_client.dart';

class TopProductsReportNlpService {
  const TopProductsReportNlpService();

  Future<TopProductsReportFilters> parseFiltersFromText(String text) async {
    final system = '''
Eres un parser de filtros para un reporte de productos más vendidos.
Solo respondes con un JSON válido, sin explicación adicional.

Campos posibles (todas opcionales):
- "fecha_inicio": string en formato YYYY-MM-DD o ISO (ej: "2025-01-10")
- "fecha_fin": string
- "categoria": string con el nombre de la categoría (o null)
- "subcategoria": string con el nombre de la subcategoría (o null)
- "marca": string con el nombre de la marca (o null)
- "limit": entero con la cantidad de productos a mostrar (ej: "top 5", "los 20 más vendidos")
- "formato": "json" | "pdf" | "excel"
    - Si el usuario dice "en pdf" o "reporte en pdf" usa "pdf".
    - Si dice "en excel", "planilla", usa "excel".
    - Si no menciona nada de archivo o exportación, usa siempre "json".

Si no puedes deducir un campo, ponlo explícitamente en null.
Ejemplo de salida:
{"fecha_inicio":"2025-01-01","fecha_fin":"2025-01-31","categoria":"celulares","subcategoria":null,"marca":"Samsung","limit":10,"formato":"pdf"}
''';

    final raw = await OpenAIClient.instance.chat(system, text.trim());
    final map = jsonDecode(raw) as Map<String, dynamic>;
    return TopProductsReportFilters.fromJson(map);
  }
}

const topProductsReportNlp = TopProductsReportNlpService();
