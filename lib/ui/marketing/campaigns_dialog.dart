// lib/ui/marketing/campaigns_dialog.dart
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../models/campaign.dart';
import '../../services/marketing/campaigns_api.dart';

String _formatCampaignDate(DateTime d) {
  return DateFormat('dd/MM/yyyy HH:mm').format(d);
}

Future<void> showActiveCampaignsDialog(BuildContext context) async {
  try {
    final campanas = await campaignsApi.activeNow();
    if (campanas.isEmpty) return;

    await showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'campaigns-dialog',
      barrierColor: Colors.black.withOpacity(0.35),
      transitionDuration: const Duration(milliseconds: 280),
      pageBuilder: (_, __, ___) => const SizedBox.shrink(),
      transitionBuilder: (ctx, anim, __, ___) {
        final curved = CurvedAnimation(
          parent: anim,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );

        return BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: 3 * curved.value,
            sigmaY: 3 * curved.value,
          ),
          child: Transform.translate(
            offset: Offset(0, (1 - curved.value) * 28),
            child: Opacity(
              opacity: curved.value,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: _CampaignsCard(
                    campanas: campanas,
                    onClose: () => Navigator.of(ctx).pop(),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  } catch (e, st) {
    debugPrint('Error campañas activas: $e');
    debugPrint('$st');
  }
}

class _CampaignsCard extends StatelessWidget {
  final List<Campaign> campanas;
  final VoidCallback onClose;

  const _CampaignsCard({
    required this.campanas,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final surface = const Color(0xFF0F172A);
    final accent = const Color(0xFFC4B5FD); // lila parecido al de tu botón
    final iconColor = const Color(0xFF28D9FA);

    return Card(
      color: surface.withOpacity(0.98),
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header con icono + título + X
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: iconColor.withOpacity(0.16),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: iconColor.withOpacity(0.35)),
                  ),
                  child: Icon(
                    Icons.campaign_outlined,
                    size: 26,
                    color: iconColor,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Text(
                        'Campañas activas',
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 18,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Aprovecha las promociones disponibles en este momento.',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: onClose,
                  icon: const Icon(Icons.close),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                )
              ],
            ),

            const SizedBox(height: 12),
            const Divider(height: 1, color: Colors.white12),
            const SizedBox(height: 8),

            // Lista de campañas (scrollable)
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 260),
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: campanas.length,
                separatorBuilder: (_, __) =>
                    const Divider(height: 1, color: Colors.white12),
                itemBuilder: (_, i) {
                  final c = campanas[i];
                  final rango =
                      '${_formatCampaignDate(c.fechaInicio)} - ${_formatCampaignDate(c.fechaFin)}';

                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          c.nombre,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),
                        if (c.descripcion.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            c.descripcion,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 13,
                            ),
                          ),
                        ],
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(
                              Icons.schedule,
                              size: 14,
                              color: Colors.white54,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                rango,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Colors.white54,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),

            const SizedBox(height: 12),

            // Botón cerrar (estilo similar a tu botón lila)
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: onClose,
                style: FilledButton.styleFrom(
                  backgroundColor: accent,
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                child: const Text('Cerrar'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
