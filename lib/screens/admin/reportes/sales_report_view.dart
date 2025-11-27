import 'dart:io';
import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:path_provider/path_provider.dart';
import 'package:open_filex/open_filex.dart';

import '../../../services/users/users_api.dart';
import '../../admin/widgets/admin_drawer.dart';
import '../../../models/sales_report.dart';
import '../../../models/sales_report_filters.dart';
import '../../../services/reportes/sales_reports_api.dart';
import '../../../services/reportes/sales_report_nlp.dart';

class AdminSalesReportView extends StatefulWidget {
  const AdminSalesReportView({super.key});

  @override
  State<AdminSalesReportView> createState() => _AdminSalesReportViewState();
}

class _AdminSalesReportViewState extends State<AdminSalesReportView> {
  String _userName = 'Administrador';
  String _role = 'ADMIN';

  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _speechAvailable = false;
  bool _isListening = false;

  String _spokenText = '';
  SalesReportFilters? _filters;
  bool _parsing = false;
  bool _loading = false;
  List<VentaRow> _ventas = [];

  @override
  void initState() {
    super.initState();
    _loadUser();
    _initSpeech();
    _loadInitialReport();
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
        onStatus: (s) {
          debugPrint('speech status: $s');
        },
        onError: (e) {
          debugPrint('speech error: $e');
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Error STT: ${e.errorMsg} (${e})'),
              ),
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
        SnackBar(
          content: Text('Excepción al inicializar STT: $e'),
        ),
      );
    }
  }

  Future<void> _loadInitialReport() async {
    try {
      setState(() {
        _loading = true;
        _ventas = [];
      });

      // Sin filtros → formato por defecto = json
      final initialFilters = SalesReportFilters();
      final ventas = await salesReportsApi.ventasPorFecha(initialFilters);

      if (!mounted) return;
      setState(() {
        _filters = initialFilters;
        _ventas = ventas;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al cargar reportes: $e')),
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
    if (_spokenText.trim().isEmpty) return;

    try {
      setState(() {
        _parsing = true;
        _ventas = [];
        _filters = null;
      });

      // 1) Pedimos al LLM que nos construya los filtros (incluye 'formato')
      final filters = await salesReportNlp.parseFiltersFromText(_spokenText);
      if (!mounted) return;

      setState(() => _filters = filters);

      setState(() {
        _parsing = false;
      });

      // 2) Si el formato es JSON → vista previa
      if (filters.formato == 'json') {
        setState(() {
          _loading = true;
          _ventas = [];
        });

        final ventas = await salesReportsApi.ventasPorFecha(filters);
        if (!mounted) return;
        setState(() {
          _ventas = ventas;
          _loading = false;
        });
      } else {
        // 3) Si es pdf / excel → descargar y abrir automáticamente
        await _downloadReporte(filters);
      }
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

  Future<void> _downloadReporte(SalesReportFilters filters) async {
    try {
      setState(() => _loading = true);

      final bytes = await salesReportsApi.descargarReporte(filters);
      if (!mounted) return;

      final ext = filters.formato == 'pdf' ? 'pdf' : 'xlsx';
      final dir = await getTemporaryDirectory();
      final file = File(
        '${dir.path}/ventas_${DateTime.now().millisecondsSinceEpoch}.$ext',
      );

      await file.writeAsBytes(bytes, flush: true);

      await OpenFilex.open(file.path);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Reporte ${filters.formato.toUpperCase()} generado.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al descargar reporte: $e')),
      );
    } finally {
      if (!mounted) return;
      setState(() => _loading = false);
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
            Text(
              'Puedes combinar:',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            SizedBox(height: 8),
            Text('• Rangos de fecha: "del 1 al 15 de enero"'),
            Text('• Estado: "solo completadas", "pendientes"'),
            Text('• Tipo de pago: "pagadas con tarjeta", "en efectivo"'),
            Text('• Cliente: "del cliente Juan Pérez"'),
            Text('• Producto o categoría: "ventas de celulares"'),
            Text('• Orden: "ordenadas de más recientes a más antiguas"'),
            SizedBox(height: 8),
            Text('• Formato: "en pdf", "en excel", "solo vista previa"'),
            SizedBox(height: 12),
            Text(
              'Ejemplos:',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            SizedBox(height: 6),
            Text('• "Ventas de marzo pagadas con tarjeta, solo completadas en pdf"'),
            Text('• "Ventas de ayer en efectivo, pendientes, en excel"'),
            Text('• "Ventas de celulares del 1 al 10 de junio"'),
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
        title: const Text('Ventas por fecha'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      drawer: AdminDrawer(
        userName: _userName,
        role: _role,
        current: AdminPage.ventasFecha,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // encabezado + botón de ayuda
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Dicta los filtros para el reporte:',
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
                'Ejemplo: "Ventas del 1 al 15 de enero pagadas con tarjeta, solo completadas en pdf".',
                style: TextStyle(color: Colors.white70, fontSize: 13),
              ),
              const SizedBox(height: 12),

              _buildVoiceCard(context),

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

  Widget _buildVoiceCard(BuildContext context) {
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
                            ? 'Pulsa el botón flotante y describe el reporte que quieres.'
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

    if (f.estadoVenta?.isNotEmpty == true) {
      chips.add('Estado: ${f.estadoVenta}');
    }
    if (f.tipoPago?.isNotEmpty == true) {
      chips.add('Tipo pago: ${f.tipoPago}');
    }
    if (f.cliente?.isNotEmpty == true) {
      chips.add('Cliente: ${f.cliente}');
    }
    if (f.categoria?.isNotEmpty == true) {
      chips.add('Categoría: ${f.categoria}');
    }
    if (f.subcategoria?.isNotEmpty == true) {
      chips.add('Subcategoría: ${f.subcategoria}');
    }
    if (f.marca?.isNotEmpty == true) {
      chips.add('Marca: ${f.marca}');
    }
    if (f.producto?.isNotEmpty == true) {
      chips.add('Producto: ${f.producto}');
    }

    chips.add('Orden: ${f.sortAsc ? "Asc" : "Desc"}');
    chips.add('Formato: ${f.formato.toUpperCase()}');

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: chips
          .map(
            (t) => Chip(
              label: Text(t),
              backgroundColor: const Color(0xFF111827),
              labelStyle: const TextStyle(color: Colors.white, fontSize: 11),
              side: const BorderSide(color: Color(0xFF4F46E5)),
            ),
          )
          .toList(),
    );
  }

  Widget _buildResults() {
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }
    if (_ventas.isEmpty) {
      return const Center(
        child: Text(
          'Sin resultados.\nDicta filtros y pulsa "Aplicar filtros".',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.white54),
        ),
      );
    }

    return ListView.separated(
      itemCount: _ventas.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (_, i) {
        final v = _ventas[i];
        final estadoColor = v.estado.toLowerCase().contains('complet')
            ? const Color(0xFF16A34A)
            : v.estado.toLowerCase().contains('pend')
                ? const Color(0xFFF97316)
                : const Color(0xFF64748B);

        return Container(
          decoration: BoxDecoration(
            color: const Color(0xFF0F172A),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFF1D4ED8)),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Column(
              children: [
                // cabecera tipo reporte
                Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment(-1, 0),
                      end: Alignment(1, 0),
                      colors: [
                        Color(0xFF1D4ED8),
                        Color(0xFF4C1D95),
                      ],
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        v.fechaVenta,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: estadoColor.withOpacity(0.16),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: estadoColor),
                        ),
                        child: Text(
                          v.estado,
                          style: TextStyle(
                            color: estadoColor,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.person_outline,
                              size: 16, color: Colors.white54),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              v.cliente ?? '—',
                              style: const TextStyle(
                                  color: Colors.white, fontSize: 13),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(Icons.credit_card,
                              size: 16, color: Colors.white54),
                          const SizedBox(width: 6),
                          Text(
                            v.tipoPago ?? '—',
                            style: const TextStyle(
                                color: Colors.white70, fontSize: 12),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Total',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                            ),
                          ),
                          Text(
                            v.total,
                            style: const TextStyle(
                              color: Color(0xFF22C55E),
                              fontWeight: FontWeight.w800,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      if (v.items.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFF020617),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: v.items
                                .map(
                                  (it) => Padding(
                                    padding:
                                        const EdgeInsets.symmetric(vertical: 2),
                                    child: Row(
                                      children: [
                                        const Icon(Icons.circle,
                                            size: 6, color: Colors.white38),
                                        const SizedBox(width: 6),
                                        Expanded(
                                          child: Text(
                                            '${it.producto} x${it.cantidad}',
                                            style: const TextStyle(
                                                color: Colors.white70,
                                                fontSize: 11),
                                          ),
                                        ),
                                        Text(
                                          it.precioUnitario,
                                          style: const TextStyle(
                                              color: Colors.white60,
                                              fontSize: 11),
                                        ),
                                      ],
                                    ),
                                  ),
                                )
                                .toList(),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
