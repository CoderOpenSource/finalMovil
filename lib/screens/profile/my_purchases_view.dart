// lib/screens/profile/my_purchases_view.dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:sistema_creditos_app/screens/profile/purchase_detail_modal.dart';
import 'package:sistema_creditos_app/services/ventas/ventas_api.dart';

class MyPurchasesView extends StatefulWidget {
  const MyPurchasesView({super.key});

  @override
  State<MyPurchasesView> createState() => _MyPurchasesViewState();
}

class _MyPurchasesViewState extends State<MyPurchasesView> {
  bool _loading = true;
  String? _error;

  int _page = 1;
  final int _pageSize = 20;
  bool _hasMore = false;

  // ===== Filtro por defecto: HOY =====
  String? _filtro = 'hoy';
  DateTime? _desde;
  DateTime? _hasta;

  final List<Venta> _items = [];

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
      final res = await ventasApi.list(
        page: _page,
        pageSize: _pageSize,
        filtro: _filtro,
        desde: _desde != null ? DateFormat('yyyy-MM-dd').format(_desde!) : null,
        hasta: _hasta != null ? DateFormat('yyyy-MM-dd').format(_hasta!) : null,
      );
      if (!mounted) return;
      setState(() {
        _items.addAll(res.results);
        _hasMore = res.next != null; // en formato custom vendrá 'more'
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
    setState(() => _filtro = null); // usar rango, no quick filter
    _fetch(reset: true);
  }

  String _money(double v) => 'Bs ${v.toStringAsFixed(2)}';

  Color _badgeColor(String s) {
    switch (s) {
      case 'pagado':
        return const Color(0xFF16A34A);
      case 'pendiente':
        return const Color(0xFFF59E0B);
      case 'fallido':
        return const Color(0xFFEF4444);
      default:
        return const Color(0xFF64748B);
    }
  }

  Color _fulfillmentColor(String s) {
    switch (s) {
      case 'preparando':
        return const Color(0xFF94A3B8);
      case 'enviado':
        return const Color(0xFF0284C7);
      case 'entregado':
        return const Color(0xFF22C55E);
      case 'devuelto':
        return const Color(0xFFEAB308);
      case 'cancelado':
        return const Color(0xFFEF4444);
      default:
        return const Color(0xFF64748B);
    }
  }

  @override
  Widget build(BuildContext context) {
    const surface = Color(0xFF0F172A);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mis compras'),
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
            // ----- Filtros -----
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
                                _desde == null
                                    ? 'Desde'
                                    : DateFormat('dd/MM/yyyy').format(_desde!),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _pickHasta,
                              icon: const Icon(Icons.date_range),
                              label: Text(
                                _hasta == null
                                    ? 'Hasta'
                                    : DateFormat('dd/MM/yyyy').format(_hasta!),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          FilledButton(
                            onPressed: _applyRange,
                            child: const Text('Aplicar'),
                          ),
                        ],
                      )
                    ],
                  ),
                ),
              ),
            ),

            // ----- Lista / vacío -----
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
                                  Icon(Icons.receipt_long_outlined, size: 48, color: Colors.white54),
                                  SizedBox(height: 12),
                                  Center(
                                    child: Text('No tienes compras para el filtro seleccionado',
                                        style: TextStyle(color: Colors.white70)),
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
                                  final v = _items[i];
                                  return Card(
                                    color: surface.withOpacity(0.95),
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                    child: ListTile(
                                      contentPadding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
                                      title: Row(
                                        children: [
                                          Text('#${v.id}', style: const TextStyle(fontWeight: FontWeight.w800)),
                                          const SizedBox(width: 8),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: _badgeColor(v.estado).withOpacity(0.18),
                                              borderRadius: BorderRadius.circular(999),
                                              border: Border.all(color: _badgeColor(v.estado).withOpacity(0.35)),
                                            ),
                                            child: Text(
                                              v.estado.toUpperCase(),
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w800,
                                                color: _badgeColor(v.estado),
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: _fulfillmentColor(v.fulfillmentStatus).withOpacity(0.18),
                                              borderRadius: BorderRadius.circular(999),
                                              border: Border.all(color: _fulfillmentColor(v.fulfillmentStatus).withOpacity(0.35)),
                                            ),
                                            child: Text(
                                              v.fulfillmentStatus.toUpperCase(),
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w800,
                                                color: _fulfillmentColor(v.fulfillmentStatus),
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
  'Fecha: ${DateTime.tryParse(v.fechaVenta) != null
      ? DateFormat('dd/MM/yyyy HH:mm').format(DateTime.parse(v.fechaVenta).toLocal())
      : v.fechaVenta}',
),
                                            const SizedBox(height: 4),
                                            Text('Total: ${_money(v.total)}'),
                                            if (v.envioFechaEnvio != null || v.envioFechaEntrega != null) ...[
                                              const SizedBox(height: 6),
                                              if (v.envioFechaEnvio != null)
                                                Text('📦 Enviado: ${DateFormat('dd/MM/yyyy HH:mm').format(v.envioFechaEnvio!)}'),
                                              if (v.envioFechaEntrega != null)
                                                Text('✅ Entregado: ${DateFormat('dd/MM/yyyy HH:mm').format(v.envioFechaEntrega!)}'),
                                            ],
                                            if ((v.envioCourier?.isNotEmpty ?? false) || (v.envioTracking?.isNotEmpty ?? false))
                                              Padding(
                                                padding: const EdgeInsets.only(top: 6),
                                                child: Text(
                                                  'Courier: ${v.envioCourier ?? '-'}  |  Tracking: ${v.envioTracking ?? '-'}',
                                                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                      trailing: Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      IconButton(
        tooltip: 'Ver detalle',
        icon: const Icon(Icons.visibility_outlined),
        onPressed: () => showPurchaseDetailModal(context, v),
      ),
      const SizedBox(width: 4),
      Text(
        _money(v.total),
        style: const TextStyle(fontWeight: FontWeight.w900),
      ),
    ],
  ),
  onTap: () => showPurchaseDetailModal(context, v),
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
