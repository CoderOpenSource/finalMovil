// lib/screens/products/product_ai_screen.dart
import 'dart:io' show Platform;
import 'package:flutter/material.dart';

// Tus pantallas:
import 'ar_scene_viewer_screen.dart'; // Scene Viewer / Quick Look
import 'model_3d_view.dart';          // Visor 3D embebido
import 'ar_native_view.dart';         // AR nativa con plugin

import '../../models/product.dart';

class ProductAiScreen extends StatelessWidget {
  final Product product;
  const ProductAiScreen({super.key, required this.product});

  @override
  Widget build(BuildContext context) {
    final has3d = product.modelos3d.isNotEmpty;
    final m = has3d ? product.modelos3d.first : null; // TODO: selector si hay varios

    void open3D() {
      if (!has3d || ((m!.glbUrl == null || m.glbUrl!.isEmpty) &&
          (m.usdzUrl == null || m.usdzUrl!.isEmpty))) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No hay URLs GLB/USDZ para este producto.')),
        );
        return;
      }
      Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => Model3DView(
          title: product.nombre,
          glbUrl: m!.glbUrl,
          usdzUrl: m.usdzUrl,
          posterUrl: m.posterUrl,
        ),
      ));
    }

    void openARScene() {
      if (!has3d || ((m!.glbUrl == null || m.glbUrl!.isEmpty) &&
          (m.usdzUrl == null || m.usdzUrl!.isEmpty))) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No hay URLs GLB/USDZ para este producto.')),
        );
        return;
      }
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ARSceneViewerScreen(
            title: product.nombre,
            glbUrl: m!.glbUrl ?? '',
            usdzUrl: m.usdzUrl,        // si hay, habilita Quick Look en iOS
            posterUrl: m.posterUrl,
          ),
        ),
      );
    }

    void openARNative() {
      if (!Platform.isAndroid) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('La AR nativa está disponible en Android.')),
        );
        return;
      }
      if (!has3d || (m!.glbUrl == null || m.glbUrl!.isEmpty)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Se requiere una URL GLB para AR nativa.')),
        );
        return;
      }
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ARNativeView(
            title: product.nombre,
            glbUrl: m!.glbUrl!,
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Experiencia 3D / AR'),
        backgroundColor: const Color(0xFF0A0F1D),
        surfaceTintColor: Colors.transparent,
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment(0, -1),
            end: Alignment(0, 1),
            colors: [Color(0xFF0B1220), Color(0xFF0A0F1D)],
          ),
        ),
        padding: const EdgeInsets.all(16),
        child: ListView(
          children: [
            Text(
              product.nombre,
              style: const TextStyle(
                color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Text(
              product.descripcion ?? 'Sin descripción',
              style: const TextStyle(color: Colors.white70, height: 1.35),
            ),
            const SizedBox(height: 20),

            // 1) Visor 3D
            _ActionCard(
              icon: Icons.threed_rotation_outlined,
              title: 'Ver modelo 3D',
              subtitle: 'Visor 3D embebido con rotación/zoom y encuadre optimizado. “Ver en AR” abre Scene Viewer de Google (Android) o Quick Look de Apple (iOS).',
              trailing: const _Badge(text: 'Embebido'),
              onTap: open3D,
            ),
            const SizedBox(height: 12),

           

            // 3) AR Nativa (plugin)
            _ActionCard(
              icon: Icons.camera_outdoor_outlined,
              title: 'AR Nativa (plugin ARCore)',
              subtitle: 'Coloca el modelo detectando planos. Gestos básicos con el plugin.',
              trailing: const _Badge(text: 'Android'),
              onTap: openARNative,
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Widget? trailing;

  const _ActionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Ink(
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.06),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white12),
          boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 10, offset: Offset(0, 6))],
        ),
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              padding: const EdgeInsets.all(12),
              child: Icon(icon, color: Colors.white, size: 28),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: const TextStyle(
                            color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16),
                        ),
                      ),
                      if (trailing != null) trailing!,
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(subtitle, style: const TextStyle(color: Colors.white70)),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: Colors.white70),
          ],
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final String text;
  const _Badge({required this.text});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white24),
      ),
      child: Text(text, style: const TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.w700)),
    );
  }
}
