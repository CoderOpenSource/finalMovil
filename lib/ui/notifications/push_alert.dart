import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// DTO simple para mostrar el modal
class PushAlertData {
  final String title;
  final String body;
  final Map<String, dynamic> data;
  const PushAlertData({required this.title, required this.body, this.data = const {}});
}

/// 👉 Navegación: redirige SIEMPRE a tu vista de notificaciones
/// Asegúrate de tener la ruta '/notifications' registrada en MaterialApp.routes
Future<void> navigateFromPushData(
  GlobalKey<NavigatorState> navigatorKey,
  Map<String, dynamic> data,
) async {
  final nav = navigatorKey.currentState;
  if (nav == null) return;

  // Limpia la pila si quieres, o simplemente push:
  // nav.pushNamed('/notifications');
  nav.pushNamed('/notifications');
}

/// Muestra el modal elegante con animación + blur.
Future<void> showPushAlert(
  BuildContext context,
  GlobalKey<NavigatorState> navigatorKey,
  PushAlertData payload, {
  String primaryLabel = 'Ver',
  String secondaryLabel = 'Cerrar',
}) async {
  await showGeneralDialog(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'push-alert',
    barrierColor: Colors.black.withOpacity(0.35),
    transitionDuration: const Duration(milliseconds: 280),
    pageBuilder: (_, __, ___) => const SizedBox.shrink(),
    transitionBuilder: (ctx, anim, __, ___) {
      final curved = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic, reverseCurve: Curves.easeInCubic);
      return BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 3 * curved.value, sigmaY: 3 * curved.value),
        child: Transform.translate(
          offset: Offset(0, (1 - curved.value) * 28),
          child: Opacity(
            opacity: curved.value,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: _PushCard(
                  payload: payload,
                  primaryLabel: primaryLabel,
                  secondaryLabel: secondaryLabel,
                  onPrimary: () async {
                    Navigator.of(ctx).pop();
                    await navigateFromPushData(navigatorKey, payload.data);
                  },
                  onSecondary: () => Navigator.of(ctx).pop(),
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}

class _PushCard extends StatelessWidget {
  final PushAlertData payload;
  final String primaryLabel;
  final String secondaryLabel;
  final VoidCallback onPrimary;
  final VoidCallback onSecondary;

  const _PushCard({
    required this.payload,
    required this.primaryLabel,
    required this.secondaryLabel,
    required this.onPrimary,
    required this.onSecondary,
  });

  @override
  Widget build(BuildContext context) {
    final surface = const Color(0xFF0F172A);
    final accent = const Color(0xFF00FFA3);
    final isWarning = (payload.data['status']?.toString().toLowerCase() == 'failed') ||
        (payload.data['error'] != null);

    final icon = isWarning ? Icons.error_outline : Icons.notifications_active_outlined;
    final iconColor = isWarning ? const Color(0xFFFF6B6B) : const Color(0xFF28D9FA);

    // Metadata opcional
    final ventaId = payload.data['venta_id']?.toString();
    final tracking = payload.data['tracking']?.toString();
    final courier = payload.data['courier']?.toString();
    final createdAt = DateTime.now();
    final createdLabel = DateFormat('dd/MM/yyyy HH:mm').format(createdAt);

    return Card(
      color: surface.withOpacity(0.98),
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                color: iconColor.withOpacity(0.16),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: iconColor.withOpacity(0.35)),
              ),
              child: Icon(icon, size: 30, color: iconColor),
            ),
            const SizedBox(height: 12),
            Text(
              payload.title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18),
            ),
            const SizedBox(height: 8),
            Text(
              payload.body,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70),
            ),
            const SizedBox(height: 10),

            // Chips informativos
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                _chip('Recibido: $createdLabel'),
                if (ventaId != null && ventaId.isNotEmpty) _chip('Pedido #$ventaId'),
                if (courier != null && courier.isNotEmpty) _chip('Courier: $courier'),
                if (tracking != null && tracking.isNotEmpty) _chip('Tracking: $tracking'),
              ],
            ),

            const SizedBox(height: 14),

            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: onSecondary,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Colors.white24),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: Text(secondaryLabel),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    onPressed: onPrimary,
                    style: FilledButton.styleFrom(
                      backgroundColor: accent,
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: Text(primaryLabel),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _chip(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white12,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white24),
      ),
      child: Text(text, style: const TextStyle(fontSize: 12)),
    );
  }
}
