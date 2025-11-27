// lib/screens/profile/my_notifications_view.dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:sistema_creditos_app/services/notificaciones/notificaciones_api2.dart';

class MyNotificationsView extends StatefulWidget {
  const MyNotificationsView({super.key});

  @override
  State<MyNotificationsView> createState() => _MyNotificationsViewState();
}

class _MyNotificationsViewState extends State<MyNotificationsView> {
  bool _loading = true;
  String? _error;

  // paginación
  int _page = 1;
  final int _pageSize = 20;
  bool _hasMore = false;

  // filtros (por defecto: hoy)
  String? _filtro = 'hoy';
  DateTime? _desde;
  DateTime? _hasta;

  final List<NotificacionItem> _items = [];

  @override
  void initState() {
    super.initState();
    _fetch(reset: true);
  }

  Future<void> _fetch({bool reset = false}) async {
    if (reset) {
      setState(() {
        _loading = true;
        _error = null;
        _page = 1;
        _items.clear();
      });
    } else {
      setState(() => _loading = true);
    }

    try {
      final res = await notificacionesApi.list(
        page: _page,
        pageSize: _pageSize,
        filtro: _filtro,
        desde: _desde != null ? DateFormat('yyyy-MM-dd').format(_desde!) : null,
        hasta: _hasta != null ? DateFormat('yyyy-MM-dd').format(_hasta!) : null,
      );
      if (!mounted) return;
      setState(() {
        _items.addAll(res.results);
        _hasMore = res.next != null; // si backend custom, next='more'
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _loadMore() async {
    if (_loading || !_hasMore) return;
    _page += 1;
    await _fetch(reset: false);
  }

  void _setQuickFilter(String? filtro) {
    setState(() {
      _filtro = filtro; // 'hoy'|'ayer'|'mes'|null
      _desde = null;
      _hasta = null;
    });
    _fetch(reset: true);
  }

  Future<void> _pickDesde() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _desde ?? now,
      firstDate: DateTime(now.year - 3),
      lastDate: DateTime(now.year + 2),
    );
    if (picked != null) {
      setState(() => _desde = picked);
    }
  }

  Future<void> _pickHasta() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _hasta ?? now,
      firstDate: DateTime(now.year - 3),
      lastDate: DateTime(now.year + 2),
    );
    if (picked != null) {
      setState(() => _hasta = picked);
    }
  }

  void _applyRange() {
    setState(() => _filtro = null); // usar rango manual
    _fetch(reset: true);
  }

  String _formatDate(DateTime? dt) {
    if (dt == null) return '-';
    return DateFormat('dd/MM/yyyy HH:mm').format(dt.toLocal());
  }

  Color _chipColor(bool leido) => leido ? const Color(0xFF22C55E) : const Color(0xFFF59E0B);

  @override
  Widget build(BuildContext context) {
    const surface = Color(0xFF0F172A);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mis notificaciones'),
        backgroundColor: const Color(0xFF0A0F1D),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment(0, -1),
            end: Alignment(0, 1),
            colors: [Color(0xFF0B1220), Color(0xFF0A0F1D)],
          ),
        ),
        child: Column(
          children: [
            // —— Filtros ——
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
              child: Card(
                color: surface.withOpacity(0.95),
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Filtros', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          FilterChip(
                            label: const Text('Hoy'),
                            selected: _filtro == 'hoy',
                            onSelected: (_) => _setQuickFilter('hoy'),
                          ),
                          FilterChip(
                            label: const Text('Ayer'),
                            selected: _filtro == 'ayer',
                            onSelected: (_) => _setQuickFilter('ayer'),
                          ),
                          FilterChip(
                            label: const Text('Este mes'),
                            selected: _filtro == 'mes',
                            onSelected: (_) => _setQuickFilter('mes'),
                          ),
                          FilterChip(
                            label: const Text('Rango personalizado'),
                            selected: _filtro == null && (_desde != null || _hasta != null),
                            onSelected: (_) {},
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _pickDesde,
                              icon: const Icon(Icons.date_range),
                              label: Text(
                                _desde == null ? 'Desde' : DateFormat('dd/MM/yyyy').format(_desde!),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _pickHasta,
                              icon: const Icon(Icons.date_range),
                              label: Text(
                                _hasta == null ? 'Hasta' : DateFormat('dd/MM/yyyy').format(_hasta!),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          FilledButton(
                            onPressed: _applyRange,
                            child: const Text('Aplicar'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // —— Lista / vacío ——
            Expanded(
              child: RefreshIndicator(
                onRefresh: () => _fetch(reset: true),
                child: _error != null
                    ? ListView(
                        children: [
                          Padding(
                            padding: const EdgeInsets.all(18),
                            child: Text('Error: $_error', style: const TextStyle(color: Colors.redAccent)),
                          ),
                        ],
                      )
                    : _loading && _items.isEmpty
                        ? const Center(child: CircularProgressIndicator())
                        : _items.isEmpty
                            ? ListView(
                                padding: const EdgeInsets.all(24),
                                children: const [
                                  SizedBox(height: 80),
                                  Icon(Icons.notifications_none, size: 48, color: Colors.white54),
                                  SizedBox(height: 12),
                                  Center(
                                    child: Text(
                                      'No tienes notificaciones para el filtro seleccionado',
                                      style: TextStyle(color: Colors.white70),
                                    ),
                                  ),
                                ],
                              )
                            : ListView.builder(
                                padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                                itemCount: _items.length + (_hasMore ? 1 : 0),
                                itemBuilder: (ctx, i) {
                                  if (i >= _items.length) {
                                    _loadMore();
                                    return const Padding(
                                      padding: EdgeInsets.all(16),
                                      child: Center(child: CircularProgressIndicator(strokeWidth: 2.5)),
                                    );
                                  }
                                  final n = _items[i];
                                  return Card(
                                    color: surface.withOpacity(0.95),
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                    child: ListTile(
                                      contentPadding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
                                      title: Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              n.titulo,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(fontWeight: FontWeight.w800),
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: _chipColor(n.leido).withOpacity(0.18),
                                              borderRadius: BorderRadius.circular(999),
                                              border: Border.all(color: _chipColor(n.leido).withOpacity(0.35)),
                                            ),
                                            child: Text(
                                              n.leido ? 'LEÍDA' : 'NUEVA',
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w800,
                                                color: _chipColor(n.leido),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      subtitle: Padding(
                                        padding: const EdgeInsets.only(top: 6),
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              n.mensaje,
                                              style: const TextStyle(color: Colors.white70),
                                            ),
                                            const SizedBox(height: 6),
                                            Text(
                                              'Fecha: ${_formatDate(n.fechaCreacion)}',
                                              style: const TextStyle(fontSize: 12, color: Colors.white60),
                                            ),
                                          ],
                                        ),
                                      ),
                                      // en notificaciones no ponemos trailing de monto; dejamos limpio.
                                      onTap: () {
                                        // Podrías navegar a una pantalla específica según data
                                        // si en el futuro amplías el modelo con "screen" o "payload".
                                      },
                                    ),
                                  );
                                },
                              ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
