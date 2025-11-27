// lib/widgets/session_expired_dialog.dart
import 'package:flutter/material.dart';
import 'package:sistema_creditos_app/services/core/token_storage.dart';

class SessionExpiredDialog extends StatelessWidget {
  final bool force; // si true, no se puede cerrar con back ni tocando afuera
  const SessionExpiredDialog({super.key, this.force = true});

  Future<void> _goToLogin(BuildContext context) async {
    try {
      await TokenStorage().clearSession(); // elimina access/refresh/user
    } catch (_) {}
    if (!context.mounted) return;

    // Navega al login y limpia todo el back stack:
    Navigator.of(context).pushNamedAndRemoveUntil('/login', (route) => false);
    // Si usas GoRouter:
    // context.go('/login');
  }

  @override
  Widget build(BuildContext context) {
    final content = Dialog(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text("Sesión expirada",
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18)),
              const SizedBox(height: 8),
              const Text(
                "Tu sesión ha caducado. Debes iniciar sesión nuevamente.",
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => _goToLogin(context),
                  icon: const Icon(Icons.logout_rounded, size: 18),
                  label: const Text("Ir al login"),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (!force) return content;

    // Evita cerrar con back/gesto si 'force' es true:
    return WillPopScope(
      onWillPop: () async => false,
      child: content,
    );
  }
}

/// Helper para mostrar el modal:
Future<void> showSessionExpiredDialog(BuildContext context, {bool force = true}) {
  return showDialog<void>(
    context: context,
    barrierDismissible: !force,
    builder: (_) => SessionExpiredDialog(force: force),
  );
}
