import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

import '../../../services/users/users_api.dart';
import '../../admin/widgets/admin_drawer.dart';
import '../../../models/inventory_report.dart';
import '../../../models/inventory_report_filters.dart';
import '../../../services/reportes/inventory_reports_api.dart';
import '../../../services/reportes/inventory_report_nlp.dart';

class AdminInventoryReportView extends StatefulWidget {
  const AdminInventoryReportView({super.key});

  @override
  State<AdminInventoryReportView> createState() =>
      _AdminInventoryReportViewState();
}

class _AdminInventoryReportViewState extends State<AdminInventoryReportView> {
  String _userName = 'Administrador';
  String _role = 'ADMIN';

  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _speechAvailable = false;
  bool _isListening = false;

  String _spokenText = '';
  InventoryReportFilters? _filters;
  bool _parsing = false;
  bool _loading = false;

  InventoryPreviewResponse? _preview;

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

      final initialFilters = InventoryReportFilters();
      final preview = await inventoryReportsApi.getInventario(initialFilters);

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
        SnackBar(content: Text('Error al cargar inventario: $e')),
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

      final filters = await inventoryReportNlp.parseFiltersFromText(text);
      setState(() => _filters = filters);

      setState(() {
        _parsing = false;
        _loading = true;
      });

      final preview = await inventoryReportsApi.getInventario(filters);

      // Descarga automática si pidió pdf/excel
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

  Future<void> _autoDownload(InventoryReportFilters filters) async {
    try {
      final Uint8List bytes = await inventoryReportsApi.descargar(filters);
      // TODO: guardar/compartir bytes con path_provider + share, etc.
      // De momento solo mostramos un mensaje:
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
            Text('• Rangos de fecha: "del 1 al 15 de enero"'),
            Text('• Tipo de movimiento: "solo entradas", "solo salidas"'),
            Text('• Categoría / marca / producto'),
            Text('• Bajo mínimo: "solo productos bajo mínimo"'),
            Text('• Orden: "movimientos más recientes primero"'),
            Text('• Formato: "en pdf", "en excel"'),
            SizedBox(height: 12),
            Text('Ejemplos:', style: TextStyle(fontWeight: FontWeight.w600)),
            SizedBox(height: 6),
            Text('• "Inventario actual de celulares Samsung, bajo mínimo, en pdf"'),
            Text('• "Movimientos de salida de febrero en excel"'),
            Text('• "Stock bajo mínimo de la categoría laptops"'),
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
        title: const Text('Reporte de inventario'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      drawer: AdminDrawer(
        userName: _userName,
        role: _role,
        current: AdminPage.inventarioActual,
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
                      'Dicta cómo quieres el reporte de inventario:',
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
                'Ejemplo: "Inventario actual de celulares Samsung bajo mínimo, en excel".',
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
                            ? 'Pulsa el botón flotante y describe el reporte de inventario que quieres.'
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
    if (f.producto?.isNotEmpty == true) {
      chips.add('Producto: ${f.producto}');
    }
    if (f.tipo?.isNotEmpty == true) {
      chips.add('Tipo: ${f.tipo}');
    }
    if (f.bajoMinimo) {
      chips.add('Solo bajo mínimo');
    }

    chips.add('Orden mov: ${f.sortAsc ? "Asc" : "Desc"}');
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
    if (_preview == null) {
      return const Center(
        child: Text(
          'Sin datos.\nDicta filtros y pulsa "Aplicar filtros".',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.white54),
        ),
      );
    }

    final summary = _preview!.summary;
    final stock = _preview!.stock;
    final movimientos = _preview!.movimientos;

    return ListView(
      children: [
        // Resumen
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
                'Resumen de inventario',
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
                  Text('Productos: ${summary.totalProductos}',
                      style: const TextStyle(color: Colors.white70)),
                  Text('Unidades: ${summary.totalUnidades}',
                      style: const TextStyle(color: Colors.white70)),
                  Text(
                      'Valor inventario: ${summary.valorInventario.toStringAsFixed(2)}',
                      style: const TextStyle(color: Colors.white70)),
                  Text('Movimientos: ${summary.totalMovimientos}',
                      style: const TextStyle(color: Colors.white70)),
                  Text('Entradas: ${summary.totalEntradas}',
                      style: const TextStyle(color: Colors.white70)),
                  Text('Salidas: ${summary.totalSalidas}',
                      style: const TextStyle(color: Colors.white70)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Stock
        const Text(
          'Stock actual',
          style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              fontSize: 14),
        ),
        const SizedBox(height: 6),
        if (stock.isEmpty)
          const Text(
            'Sin filas de stock.',
            style: TextStyle(color: Colors.white54),
          )
        else
          ...stock.map((s) => _buildStockCard(s)),

        const SizedBox(height: 16),
        const Text(
          'Movimientos recientes',
          style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              fontSize: 14),
        ),
        const SizedBox(height: 6),
        if (movimientos.isEmpty)
          const Text(
            'Sin movimientos en el rango.',
            style: TextStyle(color: Colors.white54),
          )
        else
          ...movimientos.map((m) => _buildMovimientoCard(m)),
      ],
    );
  }

  Widget _buildStockCard(StockRow s) {
    final isLow = s.stock <= s.puntoReorden && s.puntoReorden > 0;
    final pillColor = isLow ? const Color(0xFFDC2626) : const Color(0xFF22C55E);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isLow ? const Color(0xFFDC2626) : const Color(0xFF1D4ED8),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            s.producto,
            style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
                fontSize: 13),
          ),
          const SizedBox(height: 4),
          Text(
            '${s.categoria} • ${s.subcategoria} • ${s.marca}',
            style:
                const TextStyle(color: Colors.white54, fontSize: 11),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: pillColor.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      'Stock: ${s.stock}',
                      style: TextStyle(
                        color: pillColor,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Reorden: ${s.puntoReorden}',
                    style: const TextStyle(
                        color: Colors.white60, fontSize: 11),
                  ),
                ],
              ),
              Text(
                s.valor.toStringAsFixed(2),
                style: const TextStyle(
                  color: Color(0xFF22C55E),
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMovimientoCard(MovimientoRow m) {
    final isEntrada = m.tipo == 'entrada';
    final color = isEntrada ? const Color(0xFF22C55E) : const Color(0xFFEF4444);
    final tipoLabel = isEntrada ? 'Entrada' : 'Salida';

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFF020617),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF1E293B)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            m.fecha ?? '-',
            style: const TextStyle(
              color: Colors.white54,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            m.producto,
            style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
                fontSize: 13),
          ),
          const SizedBox(height: 4),
          Text(
            '${m.categoria} • ${m.subcategoria} • ${m.marca}',
            style:
                const TextStyle(color: Colors.white54, fontSize: 11),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '$tipoLabel x${m.cantidad}',
                  style: TextStyle(
                    color: color,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (m.descripcion.isNotEmpty)
                Expanded(
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: Text(
                      m.descripcion,
                      textAlign: TextAlign.end,
                      style: const TextStyle(
                          color: Colors.white60, fontSize: 11),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
