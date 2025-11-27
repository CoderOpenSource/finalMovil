import 'dart:convert';

import '../../models/sales_report_filters.dart';
import '../ai/openai_client.dart';

class SalesReportNlpService {
  const SalesReportNlpService();

  Future<SalesReportFilters> parseFiltersFromText(String text) async {
    final system = '''
Eres un parser de filtros para un reporte de ventas.
Solo respondes con un JSON válido, sin explicación adicional.

Campos posibles (todas opcionales):
- "fecha_inicio": string en formato YYYY-MM-DD o ISO (ej: "2025-01-10")
- "fecha_fin": string
- "cliente": string con nombre completo, username o CI del cliente (o null)
- "tipo_pago": string con el nombre del tipo de pago (ej: "efectivo", "tarjeta") (o null)
- "estado": string como "pendiente", "pagado", "fallido" etc. (o null)
- "categoria": string con el nombre de la categoría (o null)
- "subcategoria": string con el nombre de la subcategoría (o null)
- "marca": string con el nombre de la marca (o null)
- "producto": string con el nombre o código de barra del producto (o null)
- "order": "asc" o "desc" (orden por fecha)
- "formato": "json" | "pdf" | "excel"
    - Si el usuario dice "en pdf" o "reporte en pdf" usa "pdf".
    - Si dice "en excel", "planilla", usa "excel".
    - Si no menciona nada de archivo o exportación, usa siempre "json".

Si no puedes deducir un campo, ponlo explícitamente en null.
Ejemplo de salida:
{"fecha_inicio":"2025-01-01","fecha_fin":"2025-01-31","cliente":"Juan Pérez","tipo_pago":"tarjeta","estado":"pagado","categoria":null,"subcategoria":null,"marca":null,"producto":null,"order":"desc","formato":"pdf"}
''';

    final raw = await OpenAIClient.instance.chat(system, text.trim());
    final map = jsonDecode(raw) as Map<String, dynamic>;
    return SalesReportFilters.fromJson(map);
  }
}

const salesReportNlp = SalesReportNlpService();
