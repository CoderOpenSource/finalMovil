import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

import '../../../services/users/users_api.dart';
import '../../admin/widgets/admin_drawer.dart';
import '../../../models/active_users_report.dart';
import '../../../models/active_users_report_filters.dart';
import '../../../services/reportes/active_users_reports_api.dart';
import '../../../services/reportes/active_users_report_nlp.dart';

class AdminActiveUsersReportView extends StatefulWidget {
  const AdminActiveUsersReportView({super.key});

  @override
  State<AdminActiveUsersReportView> createState() =>
      _AdminActiveUsersReportViewState();
}

class _AdminActiveUsersReportViewState
    extends State<AdminActiveUsersReportView> {
  String _userName = 'Administrador';
  String _role = 'ADMIN';

  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _speechAvailable = false;
  bool _isListening = false;

  String _spokenText = '';
  ActiveUsersReportFilters? _filters;
  bool _parsing = false;
  bool _loading = false;

  ActiveUsersPreviewResponse? _preview;

  @override
  void initState() {
    super.initState();
    _loadUser();
    _initSpeech();
    _loadInitial();
  }

  Future<void> _loadUser() async {
    try {
      final u = await usersApi.getMineFromStorage();
      if (!mounted) return;
      setState(() {
        _userName = (u?.fullName.isNotEmpty == true
            ? u!.fullName
            : (u?.username ?? 'Administrador'));
        _role = (u?.role ?? 'ADMIN').toUpperCase();
      });
    } catch (_) {}
  }

  Future<void> _initSpeech() async {
    try {
      final available = await _speech.initialize(
        debugLogging: true,
        onStatus: (s) => debugPrint('speech status: $s'),
        onError: (e) {
          debugPrint('speech error: $e');
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Error STT: ${e.errorMsg} ($e)')),
            );
          }
        },
      );

      if (!mounted) return;
      setState(() => _speechAvailable = available);
    } catch (e) {
      debugPrint('speech init exception: $e');
      if (!mounted) return;
      setState(() => _speechAvailable = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Excepción al inicializar STT: $e')),
      );
    }
  }

  Future<void> _loadInitial() async {
    try {
      setState(() {
        _loading = true;
        _preview = null;
      });

      final initialFilters = ActiveUsersReportFilters();
      final preview =
          await activeUsersReportsApi.getUsuariosActivos(initialFilters);

      if (!mounted) return;
      setState(() {
        _filters = initialFilters;
        _preview = preview;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al cargar usuarios activos: $e')),
      );
    }
  }

  void _toggleListening() async {
    if (!_speechAvailable) return;

    if (_isListening) {
      await _speech.stop();
      setState(() => _isListening = false);
      return;
    }

    setState(() {
      _spokenText = '';
      _isListening = true;
    });

    await _speech.listen(
      localeId: 'es_ES',
      onResult: (res) {
        setState(() => _spokenText = res.recognizedWords);
      },
    );
  }

  Future<void> _parseFiltersAndLoad() async {
    final text = _spokenText.trim();
    if (text.isEmpty) return;

    try {
      setState(() {
        _parsing = true;
        _preview = null;
        _filters = null;
      });

      final filters = await activeUsersReportNlp.parseFiltersFromText(text);
      setState(() => _filters = filters);

      setState(() {
        _parsing = false;
        _loading = true;
      });

      final preview = await activeUsersReportsApi.getUsuariosActivos(filters);

      // descarga automática si se pidió pdf/excel
      if (filters.formato != 'json') {
        await _autoDownload(filters);
      }

      if (!mounted) return;
      setState(() {
        _preview = preview;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _parsing = false;
        _loading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al procesar filtros: $e')),
      );
    }
  }

  Future<void> _autoDownload(ActiveUsersReportFilters filters) async {
    try {
      final Uint8List bytes = await activeUsersReportsApi.descargar(filters);
      // TODO: guardar/compartir bytes usando path_provider + share si quieres.
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Reporte ${filters.formato.toUpperCase()} generado para los filtros actuales.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al descargar reporte: $e')),
      );
    }
  }

  void _showFiltersHelp() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF020617),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('¿Qué filtros puedo decir?'),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Puedes combinar:', style: TextStyle(fontWeight: FontWeight.w600)),
            SizedBox(height: 8),
            Text('• "Usuarios más activos de este mes"'),
            Text('• "Últimos logins de administradores"'),
            Text('• "Solo usuarios activos con más de 10 acciones"'),
            Text('• "Actividad desde móvil de los vendedores, en pdf"'),
            SizedBox(height: 12),
            Text('Pistas:', style: TextStyle(fontWeight: FontWeight.w600)),
            SizedBox(height: 6),
            Text('• Modo login: "últimos inicios de sesión", "quién se logueó"'),
            Text('• Modo actividad: "más activos", "más acciones", "bitácora"'),
            Text('• Filtrar por rol: "solo vendedores", "solo clientes"'),
            Text('• Formato: "en pdf", "en excel"'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cerrar'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const bg = Color(0xFF020617);
    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        title: const Text('Usuarios activos'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      drawer: AdminDrawer(
        userName: _userName,
        role: _role,
        current: AdminPage.usuariosActivos,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Dicta cómo quieres el reporte de usuarios activos:',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _showFiltersHelp,
                    icon: const Icon(Icons.help_outline, size: 18),
                    label: const Text('Ver filtros'),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              const Text(
                'Ejemplo: "Usuarios más activos de este mes, solo activos, en excel".',
                style: TextStyle(color: Colors.white70, fontSize: 13),
              ),
              const SizedBox(height: 12),

              _buildVoiceCard(),

              const SizedBox(height: 12),

              if (_filters != null) _buildFiltersSummary(),

              const SizedBox(height: 12),

              Expanded(child: _buildResults()),
            ],
          ),
        ),
      ),
      floatingActionButton: _speechAvailable
          ? FloatingActionButton.extended(
              onPressed: (_parsing || _loading) ? null : _toggleListening,
              icon: Icon(_isListening ? Icons.stop : Icons.mic),
              label: Text(_isListening ? 'Detener' : 'Hablar'),
              backgroundColor:
                  _isListening ? Colors.redAccent : const Color(0xFF22C55E),
            )
          : null,
    );
  }

  Widget _buildVoiceCard() {
    final isBusy = _parsing || _loading;
    return Card(
      color: const Color(0xFF0B1120),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                Icon(
                  Icons.mic_rounded,
                  color: _isListening ? Colors.redAccent : Colors.white70,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _spokenText.isEmpty
                        ? (_speechAvailable
                            ? 'Pulsa el botón flotante y describe el reporte de usuarios que quieres.'
                            : 'Reconocimiento de voz no disponible en este dispositivo.')
                        : _spokenText,
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton(
                onPressed: (!_isListening &&
                        !isBusy &&
                        _spokenText.trim().isNotEmpty)
                    ? _parseFiltersAndLoad
                    : null,
                child: _parsing
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Aplicar filtros'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFiltersSummary() {
    final f = _filters!;
    final chips = <String>[];

    if (f.fechaInicio != null || f.fechaFin != null) {
      chips.add('Fecha: ${f.fechaInicio ?? "?"} → ${f.fechaFin ?? "?"}');
    }

    chips.add('Modo: ${f.modo}');

    if (f.modo == 'actividad' && (f.minAcciones ?? 1) > 1) {
      chips.add('Min. acciones: ${f.minAcciones}');
    }

    if (f.dispositivo?.isNotEmpty == true) {
      chips.add('Dispositivo: ${f.dispositivo}');
    }
    if (f.rol?.isNotEmpty == true) {
      chips.add('Rol: ${f.rol}');
    }
    if (f.activo) {
      chips.add('Solo activos');
    }
    if (f.q?.isNotEmpty == true) {
      chips.add('Buscar: "${f.q}"');
    }
    if (f.orden?.isNotEmpty == true) {
      chips.add('Orden: ${f.orden}');
    }

    chips.add('Formato: ${f.formato.toUpperCase()}');

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: chips
          .map(
            (t) => Chip(
              label: Text(t),
              backgroundColor: const Color(0xFF111827),
              labelStyle:
                  const TextStyle(color: Colors.white, fontSize: 11),
              side: const BorderSide(color: Color(0xFF4F46E5)),
            ),
          )
          .toList(),
    );
  }

  Widget _buildResults() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_preview == null || _preview!.results.isEmpty) {
      return const Center(
        child: Text(
          'Sin resultados.\nDicta filtros y pulsa "Aplicar filtros".',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.white54),
        ),
      );
    }

    final summary = _preview!.summary;
    final rows = _preview!.results;

    return ListView(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFF0B1120),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFF1D4ED8)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Resumen de usuarios',
                style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 14),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 12,
                runSpacing: 6,
                children: [
                  Text('Modo: ${summary.modo}',
                      style: const TextStyle(color: Colors.white70)),
                  Text('Usuarios: ${summary.totalUsuarios}',
                      style: const TextStyle(color: Colors.white70)),
                  Text(
                      'Rango aplicado: ${summary.rangoAplicado ? "Sí" : "No"}',
                      style: const TextStyle(color: Colors.white70)),
                  if (summary.modo == 'actividad' &&
                      (summary.minAcciones ?? 1) > 1)
                    Text('Min. acciones: ${summary.minAcciones}',
                        style: const TextStyle(color: Colors.white70)),
                  if (summary.dispositivo != null)
                    Text('Disp: ${summary.dispositivo}',
                        style: const TextStyle(color: Colors.white70)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        ...rows.map(_buildUserCard),
      ],
    );
  }

  Widget _buildUserCard(ActiveUserRow u) {
    final colorRol = u.rol == 'Administrador'
        ? const Color(0xFFFB923C)
        : u.rol == 'Vendedor'
            ? const Color(0xFF38BDF8)
            : const Color(0xFF8B5CF6);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
            color: u.activo ? const Color(0xFF22C55E) : Colors.grey.shade800),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                u.activo ? Icons.circle : Icons.circle_outlined,
                size: 10,
                color: u.activo ? const Color(0xFF22C55E) : Colors.grey,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  u.username,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
              ),
              if (u.rol != null)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: colorRol.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    u.rol!,
                    style: TextStyle(
                      color: colorRol,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
          if ((u.nombre ?? '').isNotEmpty || (u.email ?? '').isNotEmpty)
            const SizedBox(height: 4),
          if ((u.nombre ?? '').isNotEmpty)
            Text(
              u.nombre!,
              style:
                  const TextStyle(color: Colors.white70, fontSize: 11),
            ),
          if ((u.email ?? '').isNotEmpty)
            Text(
              u.email!,
              style:
                  const TextStyle(color: Colors.white60, fontSize: 11),
            ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              if (u.acciones != null)
                Text(
                  'Acciones: ${u.acciones}',
                  style: const TextStyle(
                      color: Colors.white70, fontSize: 11),
                ),
              if ((u.ultimoLogin ?? '').isNotEmpty)
                Text(
                  'Último login: ${u.ultimoLogin}',
                  style: const TextStyle(
                      color: Colors.white60, fontSize: 11),
                ),
            ],
          ),
          if ((u.ultimaAccion ?? '').isNotEmpty ||
              (u.dispositivo ?? '').isNotEmpty)
            const SizedBox(height: 4),
          if ((u.ultimaAccion ?? '').isNotEmpty)
            Text(
              'Última acción: ${u.ultimaAccion}',
              style:
                  const TextStyle(color: Colors.white60, fontSize: 11),
            ),
          if ((u.dispositivo ?? '').isNotEmpty)
            Text(
              'Dispositivo: ${u.dispositivo}',
              style:
                  const TextStyle(color: Colors.white60, fontSize: 11),
            ),
        ],
      ),
    );
  }
}
