// lib/views/admin/reportes/admin_top_products_report_view.dart
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:path_provider/path_provider.dart';
import 'package:open_filex/open_filex.dart';

import '../../../services/users/users_api.dart';
import '../../admin/widgets/admin_drawer.dart';
import '../../../models/top_products_report.dart';
import '../../../models/top_products_report_filters.dart';
import '../../../services/reportes/top_products_reports_api.dart';
import '../../../services/reportes/top_products_report_nlp.dart';

class AdminTopProductsReportView extends StatefulWidget {
  const AdminTopProductsReportView({super.key});

  @override
  State<AdminTopProductsReportView> createState() =>
      _AdminTopProductsReportViewState();
}

class _AdminTopProductsReportViewState
    extends State<AdminTopProductsReportView> {
  String _userName = 'Administrador';
  String _role = 'ADMIN';

  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _speechAvailable = false;
  bool _isListening = false;

  String _spokenText = '';
  TopProductsReportFilters? _filters;
  bool _parsing = false;
  bool _loading = false;
  List<TopProductRow> _items = [];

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

  Future<void> _loadInitialReport() async {
    try {
      setState(() {
        _loading = true;
        _items = [];
      });

      final initialFilters = TopProductsReportFilters(limit: 10);
      final items = await topProductsReportsApi.productosMasVendidos(initialFilters);

      if (!mounted) return;
      setState(() {
        _filters = initialFilters;
        _items = items;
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
        _items = [];
        _filters = null;
      });

      final filters =
          await topProductsReportNlp.parseFiltersFromText(_spokenText);
      if (!mounted) return;

      setState(() => _filters = filters);
      setState(() => _parsing = false);

      if (filters.formato == 'json') {
        setState(() {
          _loading = true;
          _items = [];
        });

        final items = await topProductsReportsApi.productosMasVendidos(filters);
        if (!mounted) return;
        setState(() {
          _items = items;
          _loading = false;
        });
      } else {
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

  Future<void> _downloadReporte(TopProductsReportFilters filters) async {
    try {
      setState(() => _loading = true);

      final bytes = await topProductsReportsApi.descargarReporte(filters);
      if (!mounted) return;

      final ext = filters.formato == 'pdf' ? 'pdf' : 'xlsx';
      final dir = await getTemporaryDirectory();
      final file = File(
        '${dir.path}/top_productos_${DateTime.now().millisecondsSinceEpoch}.$ext',
      );

      await file.writeAsBytes(bytes, flush: true);
      await OpenFilex.open(file.path);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content:
              Text('Reporte ${filters.formato.toUpperCase()} generado.'),
        ),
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
            Text('• Rangos de fecha: "del 1 al 31 de enero"'),
            Text('• Categoría: "solo celulares", "solo electrodomésticos"'),
            Text('• Marca: "solo Samsung", "solo LG"'),
            Text('• Límite: "los 5 más vendidos", "top 20 productos"'),
            Text('• Formato: "en pdf", "en excel", "solo vista previa"'),
            SizedBox(height: 12),
            Text(
              'Ejemplos:',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            SizedBox(height: 6),
            Text(
                '• "Top 10 productos más vendidos de enero en pdf solo celulares"'),
            Text(
                '• "Productos más vendidos de marzo, marca Samsung, en excel"'),
            Text('• "Top 5 productos más vendidos de la última semana"'),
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
        title: const Text('Productos más vendidos'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      drawer: AdminDrawer(
        userName: _userName,
        role: _role,
        current: AdminPage.ventasFecha, // o crea un AdminPage.productosMasVendidos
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
                'Ejemplo: "Top 10 productos más vendidos de enero en pdf, solo celulares Samsung".',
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
    if (f.categoria?.isNotEmpty == true) {
      chips.add('Categoría: ${f.categoria}');
    }
    if (f.subcategoria?.isNotEmpty == true) {
      chips.add('Subcategoría: ${f.subcategoria}');
    }
    if (f.marca?.isNotEmpty == true) {
      chips.add('Marca: ${f.marca}');
    }
    if (f.limit != null) {
      chips.add('Top: ${f.limit}');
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
              labelStyle: const TextStyle(color: Colors.white, fontSize: 11),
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
    if (_items.isEmpty) {
      return const Center(
        child: Text(
          'Sin resultados.\nDicta filtros y pulsa "Aplicar filtros".',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.white54),
        ),
      );
    }

    return ListView.separated(
      itemCount: _items.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (_, i) {
        final p = _items[i];
        final bajoMinimo = (p.stock ?? 0) <= (p.puntoReorden ?? 0);

        return Container(
          decoration: BoxDecoration(
            color: const Color(0xFF0F172A),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: bajoMinimo
                  ? const Color(0xFFDC2626)
                  : const Color(0xFF1D4ED8),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // título
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        p.producto,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    Text(
                      'Vendidos: ${p.totalVendido}',
                      style: const TextStyle(
                        color: Color(0xFF22C55E),
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  [
                    p.categoria,
                    p.subcategoria,
                    p.marca,
                  ].where((e) => e != null && e!.isNotEmpty).join(' • '),
                  style:
                      const TextStyle(color: Colors.white70, fontSize: 11),
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Stock: ${p.stock ?? 0} (min: ${p.puntoReorden ?? 0})',
                      style: TextStyle(
                        color: bajoMinimo
                            ? const Color(0xFFFB923C)
                            : Colors.white70,
                        fontSize: 11,
                      ),
                    ),
                    Text(
                      'Precio: ${p.precioUnitario.toStringAsFixed(2)}',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                if (p.ultimaVenta != null)
                  Text(
                    'Última venta: ${p.ultimaVenta}',
                    style: const TextStyle(
                      color: Colors.white54,
                      fontSize: 11,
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
