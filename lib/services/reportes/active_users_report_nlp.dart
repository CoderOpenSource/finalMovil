// lib/services/reportes/active_users_report_nlp.dart
import 'dart:convert';

import '../../models/active_users_report_filters.dart';
import '../ai/openai_client.dart';

class ActiveUsersReportNlpService {
  const ActiveUsersReportNlpService();

  Future<ActiveUsersReportFilters> parseFiltersFromText(String text) async {
    final system = '''
Eres un parser de filtros para un reporte de usuarios activos.
Solo respondes con un JSON válido, sin explicación adicional.

El reporte puede estar basado en:
- "login": últimos inicios de sesión.
- "actividad": acciones registradas en la bitácora.

Campos posibles (todas opcionales, excepto "activo" que es booleano):

- "fecha_inicio": string en formato YYYY-MM-DD o ISO
- "fecha_fin": string
- "modo": "login" | "actividad"
    * Usa "login" si el usuario habla de "últimos inicios de sesión", "quién se logueó", etc.
    * Usa "actividad" si habla de "más activos", "acciones", "bitácora".

- "min_acciones": número entero (solo aplica si modo="actividad").
    * Usa un valor por defecto 1 si no se menciona nada pero el modo es "actividad".
    * Si dice "con al menos 10 acciones", usa 10.

- "dispositivo": texto como "web", "móvil", "desktop", "api" (o null).
    * Si el usuario dice "solo desde móvil" => "móvil".
    * Si dice "todos los dispositivos", deja null.

- "rol": nombre del rol/grupo, por ejemplo "Administrador", "Vendedor", "Cliente" (o null).

- "activo": true | false
    * true si dice "solo usuarios activos", "solo los que estén activos".
    * false en caso contrario.

- "q": texto de búsqueda libre (nombre, username, correo, ci, etc.) (o null).

- "orden": "acciones" | "login" | "nombre"
    * Si modo="actividad":
        - "más activos", "ordenados por cantidad de acciones" => "acciones".
    * Si modo="login":
        - "últimos logins", "recientes primero" => "login".
    * "orden alfabético" => "nombre".
    * Si no está claro, elige:
        - "acciones" si modo="actividad"
        - "login" si modo="login"

- "formato": "json" | "pdf" | "excel"
    * "en pdf", "reporte en pdf", "imprimir" => "pdf".
    * "en excel", "en planilla", "descargar en excel" => "excel".
    * Si no menciona nada de archivo o exportación, usa "json".

Ejemplo de salida:
{
  "fecha_inicio":"2025-01-01",
  "fecha_fin":"2025-01-31",
  "modo":"actividad",
  "min_acciones":5,
  "dispositivo":"web",
  "rol":"Vendedor",
  "activo":true,
  "q":"juan",
  "orden":"acciones",
  "formato":"excel"
}
''';

    final raw = await OpenAIClient.instance.chat(system, text.trim());
    final map = jsonDecode(raw) as Map<String, dynamic>;
    return ActiveUsersReportFilters.fromJson(map);
  }
}

const activeUsersReportNlp = ActiveUsersReportNlpService();
