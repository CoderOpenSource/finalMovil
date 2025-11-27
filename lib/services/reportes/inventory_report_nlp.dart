// lib/services/reportes/inventory_report_nlp.dart
import 'dart:convert';

import '../../models/inventory_report_filters.dart';
import '../ai/openai_client.dart';

class InventoryReportNlpService {
  const InventoryReportNlpService();

  Future<InventoryReportFilters> parseFiltersFromText(String text) async {
    final system = '''
Eres un parser de filtros para un reporte de inventario.
Solo respondes con un JSON válido, sin explicación adicional.

Este reporte combina stock actual y movimientos del inventario.

Campos posibles (todas opcionales):

- "fecha_inicio": string en formato YYYY-MM-DD o ISO (ej: "2025-01-10")
- "fecha_fin": string
- "categoria": string con el nombre de la categoría (o null)
- "subcategoria": string con el nombre de la subcategoría (o null)
- "marca": string con el nombre de la marca (o null)
- "producto": string con el nombre o código de barra del producto (o null)

- "tipo": "entrada" | "salida" (si el usuario dice "solo entradas", "salidas", etc.)
- "bajo_minimo": true | false
    - true: si dice "bajo mínimo", "casi sin stock", "punto de reorden", etc.
    - false: en caso contrario

- "order": "asc" o "desc"
    - se refiere al orden de los movimientos de inventario por fecha.
    - Si el usuario dice "más antiguos primero", "cronológico", usa "asc".
    - Si dice "más recientes primero", "últimos movimientos", usa "desc".

- "formato": "json" | "pdf" | "excel"
    - Si el usuario menciona "en pdf", "reporte en pdf", "imprimir", usa "pdf".
    - Si dice "en excel", "en planilla", "descargar en excel", usa "excel".
    - Si no menciona nada de archivo/exportación, usa siempre "json".

Si no puedes deducir un campo, ponlo explícitamente en null,
excepto "bajo_minimo" que debe ser siempre true o false (no null).

Ejemplo de salida:
{
  "fecha_inicio":"2025-01-01",
  "fecha_fin":"2025-01-31",
  "categoria":"Celulares",
  "subcategoria":null,
  "marca":"Samsung",
  "producto":null,
  "tipo":"salida",
  "bajo_minimo":true,
  "order":"desc",
  "formato":"excel"
}
''';

    final raw = await OpenAIClient.instance.chat(system, text.trim());
    final map = jsonDecode(raw) as Map<String, dynamic>;
    return InventoryReportFilters.fromJson(map);
  }
}

const inventoryReportNlp = InventoryReportNlpService();
