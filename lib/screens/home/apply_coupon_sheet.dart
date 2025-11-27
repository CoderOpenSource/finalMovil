// lib/screens/home/apply_coupon_sheet.dart
import 'package:flutter/material.dart';
import 'package:sistema_creditos_app/services/ventas/cupones_api.dart';
import '../../services/core/api_client.dart';
import '../../services/ventas/cart_api.dart';

class ApplyCouponSheet extends StatefulWidget {
  const ApplyCouponSheet({super.key});

  @override
  State<ApplyCouponSheet> createState() => _ApplyCouponSheetState();
}

class _ApplyCouponSheetState extends State<ApplyCouponSheet> {
  // Entrada manual
  final _codeCtrl = TextEditingController();

  // Mis cupones (solo disponibles para aplicar)
  List<UserCoupon> _mine = [];
  bool _loadingMine = true;
  String? _errMine;

  bool _redeeming = false;
  bool _applying = false;

  @override
  void initState() {
    super.initState();
    _fetchMine();
  }

  @override
  void dispose() {
    _codeCtrl.dispose();
    super.dispose();
  }

  // ---------------------- Data ----------------------

  Future<void> _fetchMine() async {
    setState(() {
      _loadingMine = true;
      _errMine = null;
    });
    try {
      final list = await cuponesApi.fetchMyRedemptions(estado: 'disponible');
      if (!mounted) return;
      setState(() => _mine = list);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _errMine = e.message ?? 'Error al cargar mis cupones');
    } catch (_) {
      if (!mounted) return;
      setState(() => _errMine = 'Error al cargar mis cupones');
    } finally {
      if (!mounted) return;
      setState(() => _loadingMine = false);
    }
  }

  // ---------------------- Actions ----------------------

  Future<void> _redeem(String code) async {
    final c = code.trim();
    if (c.isEmpty) return;
    setState(() => _redeeming = true);
    try {
      await cuponesApi.redeemCoupon(c);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Cupón ${c.toUpperCase()} canjeado')));
      _codeCtrl.clear();
      await _fetchMine();
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message ?? 'No se pudo canjear')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('No se pudo canjear: $e')));
    } finally {
      if (!mounted) return;
      setState(() => _redeeming = false);
    }
  }

  Future<void> _apply(String code) async {
    final c = code.trim();
    if (c.isEmpty) return;
    FocusScope.of(context).unfocus();
    setState(() => _applying = true);

    try {
      final res = await cartApi.applyCoupon(c); // ApplyCouponResult
      if (!mounted) return;

      // Si aplica directo
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Cupón aplicado: ${res.codigo} (total: ${res.total.toStringAsFixed(2)})')),
      );
      Navigator.of(context).pop(true);

    } on ApiException catch (e) {
      // fallback si el backend exige canje previo
      final msg = (e.message ?? '').toLowerCase();
      if (msg.contains('canje')) {
        try {
          await cuponesApi.redeemCoupon(c);
          final again = await cartApi.applyCoupon(c);
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Cupón canjeado y aplicado: ${again.codigo} (total: ${again.total.toStringAsFixed(2)})')),
          );
          Navigator.of(context).pop(true);
        } catch (e2) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('No se pudo canjear/aplicar: $e2')),
          );
        }
      } else {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message ?? 'No se pudo aplicar')),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No se pudo aplicar: $e')),
      );
    } finally {
      if (!mounted) return;
      setState(() => _applying = false);
    }
  }

  // ---------------------- UI ----------------------

  @override
  Widget build(BuildContext context) {
    final viewInsets = MediaQuery.of(context).viewInsets.bottom;
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          bottom: viewInsets + 16,
          top: 12,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // handle
            Container(
              width: 34,
              height: 4,
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: Colors.white12,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            const Text('Cupones', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
            const SizedBox(height: 12),

            // Row de código manual: CANJEAR y APLICAR
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _codeCtrl,
                    textCapitalization: TextCapitalization.characters,
                    decoration: const InputDecoration(
                      hintText: 'Código de cupón',
                      filled: true,
                    ),
                    onSubmitted: (_) => _apply(_codeCtrl.text), // enter aplica directo
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton(
                  onPressed: _redeeming ? null : () => _redeem(_codeCtrl.text),
                  child: _redeeming
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Text('Canjear'),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: _applying ? null : () => _apply(_codeCtrl.text),
                  child: _applying
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Text('Aplicar'),
                ),
              ],
            ),

            const SizedBox(height: 14),
            const Divider(height: 1),
            const SizedBox(height: 8),

            // Lista de "Mis cupones" (disponibles)
            SizedBox(
              height: 380,
              child: _mineList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _mineList() {
    if (_loadingMine) {
      return const Center(child: CircularProgressIndicator(strokeWidth: 2));
    }
    if (_errMine != null) {
      return _errorView(_errMine!, onRetry: _fetchMine);
    }
    if (_mine.isEmpty) {
      return const Center(child: Text('No tienes cupones disponibles.'));
    }

    return RefreshIndicator(
      onRefresh: _fetchMine,
      child: ListView.separated(
        itemCount: _mine.length,
        separatorBuilder: (_, __) => const Divider(height: 1),
        itemBuilder: (_, i) {
          final c = _mine[i];
          final tipo = c.tipo;
          final type = tipo == 'percent'
              ? '${(c.valor ?? 0).toStringAsFixed(0)}% OFF'
              : (tipo == 'fixed' ? 'Bs ${(c.valor ?? 0).toStringAsFixed(2)}' : 'Envío');
          final vigencia = 'Vigencia: ${_fmt(c.fechaInicio)} — ${_fmt(c.fechaFin)}';

          return ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(c.codigo, style: const TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text('$type • ${(c.alcance.isEmpty ? '—' : c.alcance.toUpperCase())} • $vigencia'),
            trailing: FilledButton(
              onPressed: _applying ? null : () => _apply(c.codigo),
              child: _applying
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Aplicar'),
            ),
          );
        },
      ),
    );
  }

  // ---------------------- Helpers ----------------------

  Widget _errorView(String msg, {VoidCallback? onRetry}) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(msg, textAlign: TextAlign.center),
            if (onRetry != null) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('Reintentar'),
              )
            ]
          ],
        ),
      ),
    );
  }

  String _fmt(String? iso) {
    if (iso == null || iso.isEmpty) return '—';
    try {
      final d = DateTime.parse(iso);
      String two(int n) => n.toString().padLeft(2, '0');
      return '${d.year}-${two(d.month)}-${two(d.day)}';
    } catch (_) {
      return iso;
    }
  }
}
