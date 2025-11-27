// lib/screens/coupons/my_coupons_view.dart
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart'; // <- kDebugMode + debugPrint
import 'package:sistema_creditos_app/services/ventas/cupones_api.dart';
import '../../services/core/api_client.dart'; // ApiException

class MyCouponsView extends StatefulWidget {
  const MyCouponsView({super.key});
  @override
  State<MyCouponsView> createState() => _MyCouponsViewState();
}

class _MyCouponsViewState extends State<MyCouponsView> {
  // Mis cupones (billetera)
  List<UserCoupon> _mine = [];
  bool _loadingMine = true;
  String? _errMine;
  String _estadoFiltro = 'disponible'; // disponible|usado|expirado|all

  // Input: canjear código
  final _redeemCtrl = TextEditingController();
  bool _redeeming = false;

  @override
  void initState() {
    super.initState();
    if (kDebugMode) debugPrint('[MyCoupons] init -> estado=$_estadoFiltro');
    _fetchMine();
  }

  @override
  void dispose() {
    _redeemCtrl.dispose();
    super.dispose();
  }

  // ===== DEBUG =====
  void _dumpCoupons(List<UserCoupon> data) {
    if (!kDebugMode) return;
    debugPrint('[MyCoupons] fetched ${data.length} cupon(es) (estado=$_estadoFiltro)');
    for (final c in data) {
      debugPrint('  - id=${c.id} codigo=${c.codigo} '
          'estado=${c.estado} tipo=${c.tipo} valor=${c.valor} '
          'alcance=${c.alcance} requiereCanje=${c.requiereCanje} '
          'inicio=${c.fechaInicio} fin=${c.fechaFin} '
          'creado=${c.creado} usadoEn=${c.usadoEn} expiradoEn=${c.expiradoEn}');
    }
  }

  Future<void> _fetchMine() async {
    setState(() { _loadingMine = true; _errMine = null; });
    try {
      if (kDebugMode) debugPrint('[MyCoupons] GET /cupones/mios?estado=$_estadoFiltro');
      final data = await cuponesApi.fetchMyRedemptions(estado: _estadoFiltro);
      if (!mounted) return;
      _dumpCoupons(data); // 👈 imprime lo que llegó
      setState(() { _mine = data; });
    } catch (e) {
      if (!mounted) return;
      if (kDebugMode) debugPrint('[MyCoupons] error fetchMine: $e');
      setState(() { _errMine = e.toString(); });
    } finally {
      if (!mounted) return;
      setState(() { _loadingMine = false; });
    }
  }

  Future<void> _redeemCode(String code) async {
    final c = code.trim();
    if (c.isEmpty) return;
    if (kDebugMode) debugPrint('[MyCoupons] POST /cupones/canjear codigo=$c');
    setState(() { _redeeming = true; });
    try {
      final uc = await cuponesApi.redeemCoupon(c);
      if (kDebugMode) {
        debugPrint('[MyCoupons] canjeado -> '
            'id=${uc.id} codigo=${uc.codigo} estado=${uc.estado}');
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Cupón ${c.toUpperCase()} canjeado')),
      );
      _redeemCtrl.clear();
      await _fetchMine(); // refrescar
    } on ApiException catch (e) {
      if (!mounted) return;
      if (kDebugMode) debugPrint('[MyCoupons] ApiException canjear: ${e.status} ${e.message}');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message ?? 'Error al canjear')),
      );
    } catch (e) {
      if (!mounted) return;
      if (kDebugMode) debugPrint('[MyCoupons] Unknown canjear error: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al canjear: $e')),
      );
    } finally {
      if (!mounted) return;
      setState(() { _redeeming = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    const bg = BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment(0, -1),
        end: Alignment(0, 1),
        colors: [Color(0xFF0B1220), Color(0xFF0A0F1D)],
      ),
    );

    return Scaffold(
      appBar: AppBar(
  title: const Text('Mis cupones'),
  backgroundColor: const Color(0xFF0A0F1D),
  surfaceTintColor: Colors.transparent,
  elevation: 0,
  leading: IconButton(
    tooltip: 'Volver',
    icon: const Icon(Icons.arrow_back_ios_new_rounded),
    onPressed: () => Navigator.maybePop(context),
  ),
  actions: [
    IconButton(
      tooltip: 'Recargar',
      icon: const Icon(Icons.refresh_rounded),
      onPressed: _fetchMine,
    ),
  ],
),

      body: Container(
        decoration: bg,
        child: RefreshIndicator(
          onRefresh: _fetchMine,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            children: [
              _redeemRow(),
              const SizedBox(height: 12),
              _estadoFilterRow(),
              const SizedBox(height: 12),
              if (_loadingMine)
                const Center(child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 32),
                  child: CircularProgressIndicator(),
                ))
              else if (_errMine != null)
                _errorView(_errMine!, onRetry: _fetchMine)
              else if (_mine.isEmpty)
                _emptyState('No tienes cupones en tu billetera.')
              else
                ..._mine.map(_userCouponCard),
            ],
          ),
        ),
      ),
    );
  }

  // ------- UI: Canjear ----------
  Widget _redeemRow() {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: _redeemCtrl,
            textCapitalization: TextCapitalization.characters,
            decoration: InputDecoration(
              filled: true,
              fillColor: Colors.white10,
              hintText: 'Ingresa código para CANJEAR',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Colors.white24),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Colors.white24),
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            ),
            onSubmitted: (_) => _redeemCode(_redeemCtrl.text),
          ),
        ),
        const SizedBox(width: 8),
        FilledButton.icon(
          onPressed: _redeeming ? null : () => _redeemCode(_redeemCtrl.text),
          icon: const Icon(Icons.wallet_giftcard),
          label: _redeeming ? const Text('Canjeando...') : const Text('Canjear'),
        ),
      ],
    );
  }

  // ------- UI: Filtro de estado ----------
  Widget _estadoFilterRow() {
    return Row(
      children: [
        const Text('Estado:', style: TextStyle(color: Colors.white70)),
        const SizedBox(width: 8),
        DropdownButton<String>(
          value: _estadoFiltro,
          dropdownColor: const Color(0xFF0F172A),
          items: const [
            DropdownMenuItem(value: 'disponible', child: Text('Disponibles')),
            DropdownMenuItem(value: 'usado', child: Text('Usados')),
            DropdownMenuItem(value: 'expirado', child: Text('Expirados')),
            DropdownMenuItem(value: 'all', child: Text('Todos')),
          ],
          onChanged: (v) {
            if (v == null) return;
            setState(() { _estadoFiltro = v; });
            if (kDebugMode) debugPrint('[MyCoupons] filtro cambiado -> $_estadoFiltro');
            _fetchMine();
          },
        ),
      ],
    );
  }

  // ------- Card de cupón del usuario (solo info) ----------
  Widget _userCouponCard(UserCoupon c) {
  final isDisponible = c.estado == 'disponible';
  final isExpired = c.estado == 'expirado';
  final statusColor = isDisponible
      ? const Color(0xFF00FFA3)
      : (isExpired ? const Color(0xFFFF6B6B) : const Color(0xFFFFC061));

  final tipo = c.tipo;
  final tipoLabel = tipo == 'percent'
      ? '% OFF'
      : (tipo == 'fixed' ? 'Monto' : (tipo == 'shipping' ? 'Envío' : '—'));
  final valorText = tipo == 'percent'
      ? '${(c.valor ?? 0).toStringAsFixed(0)}%'
      : (tipo == 'fixed' ? 'Bs ${(c.valor ?? 0).toStringAsFixed(2)}' : '—');

  return Card(
    color: const Color(0xF20F172A),
    elevation: 0,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: const BorderSide(color: Colors.white12),
    ),
    margin: const EdgeInsets.only(bottom: 12),
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Icono a la izquierda
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [statusColor.withOpacity(0.22), statusColor.withOpacity(0.08)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: statusColor.withOpacity(0.45)),
            ),
            child: Icon(Icons.local_offer, color: statusColor, size: 28),
          ),
          const SizedBox(width: 12),

          // Contenido principal
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Primera línea: código grande + badge de estado a la derecha
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        (c.codigo.isEmpty ? '—' : c.codigo),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _pill(
                      text: c.estado.toUpperCase(),
                      bg: statusColor.withOpacity(0.15),
                      fg: statusColor,
                      icon: isDisponible
                          ? Icons.verified_rounded
                          : (isExpired ? Icons.lock_clock : Icons.inventory_2_outlined),
                    ),
                  ],
                ),

                const SizedBox(height: 10),

                // Segunda línea: Tipo y valor del cupón bien visibles
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _pill(
                      text: tipoLabel,
                      icon: Icons.category_outlined,
                      bg: Colors.white10,
                      fg: Colors.white70,
                    ),
                    _pill(
                      text: valorText,
                      icon: Icons.savings_outlined,
                      bg: Colors.white10,
                      fg: Colors.white,
                    ),
                    _pill(
                      text: c.alcance == 'global'
                          ? 'Global'
                          : (c.alcance == 'allowlist' ? 'Allowlist' : '—'),
                      icon: Icons.public,
                      bg: Colors.white10,
                      fg: Colors.white70,
                    ),
                    if (c.requiereCanje)
                      _pill(
                        text: 'Canjeado',
                        icon: Icons.lock_open_rounded,
                        bg: Colors.white10,
                        fg: Colors.white70,
                      ),
                  ],
                ),

                const SizedBox(height: 12),
                const Divider(color: Colors.white12, height: 18),

                // Tercera línea: vigencia con icono
                _kv(
                  icon: Icons.event_rounded,
                  label: 'Vigencia',
                  value: '${_fmt(c.fechaInicio)}  →  ${_fmt(c.fechaFin)}',
                ),

                if (c.usadoEn != null) ...[
                  const SizedBox(height: 6),
                  _kv(
                    icon: Icons.check_circle_outline,
                    label: 'Usado en',
                    value: _fmt(c.usadoEn),
                    dim: true,
                  ),
                ],
                if (c.expiradoEn != null) ...[
                  const SizedBox(height: 6),
                  _kv(
                    icon: Icons.timer_off_rounded,
                    label: 'Expiró',
                    value: _fmt(c.expiradoEn),
                    dim: true,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    ),
  );
}


  // ----------------- Helpers UI -----------------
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

  Widget _emptyState(String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 48),
      child: Column(
        children: [
          const Icon(Icons.local_offer_outlined, size: 64, color: Colors.white30),
          const SizedBox(height: 10),
          Text(text, style: const TextStyle(color: Colors.white70)),
        ],
      ),
    );
  }

  Widget _badge(Color color, String text) {
    return Container(
      width: 64,
      height: 64,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [color.withOpacity(0.18), color.withOpacity(0.06)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withOpacity(0.4)),
      ),
      child: Icon(Icons.local_offer, color: color, size: 28),
    );
  }
// Pill más grande y legible
Widget _pill({
  required String text,
  Color bg = const Color(0x1AFFFFFF),
  Color fg = Colors.white,
  IconData? icon,
}) {
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
    decoration: BoxDecoration(
      color: bg,
      borderRadius: BorderRadius.circular(999),
      border: Border.all(color: Colors.white12),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 16, color: fg),
          const SizedBox(width: 6),
        ],
        Text(
          text,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: fg,
          ),
        ),
      ],
    ),
  );
}

// Fila “clave : valor” con icono para vigencia/fechas
Widget _kv({
  required IconData icon,
  required String label,
  required String? value,
  bool dim = false,
}) {
  return Row(
    crossAxisAlignment: CrossAxisAlignment.center,
    children: [
      Icon(icon, size: 16, color: dim ? Colors.white38 : Colors.white60),
      const SizedBox(width: 8),
      Text(
        '$label:',
        style: TextStyle(
          color: dim ? Colors.white54 : Colors.white70,
          fontWeight: FontWeight.w700,
        ),
      ),
      const SizedBox(width: 6),
      Expanded(
        child: Text(
          value ?? '—',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: dim ? Colors.white38 : Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    ],
  );
}

  Widget _chip({required IconData icon, required String label}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white10,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white24),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: Colors.white70),
          const SizedBox(width: 6),
          Text(label, style: const TextStyle(fontSize: 12)),
        ],
      ),
    );
  }

  String _fmt(String? iso) {
    if (iso == null || iso.isEmpty) return '—';
    try {
      final d = DateTime.parse(iso);
      String two(int n) => n.toString().padLeft(2, '0');
      return '${d.year}-${two(d.month)}-${two(d.day)} ${two(d.hour)}:${two(d.minute)}';
    } catch (_) {
      return iso;
    }
  }
  
}
