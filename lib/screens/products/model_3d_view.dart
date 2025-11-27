// lib/screens/products/model_3d_view.dart
import 'dart:io' show Platform;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:model_viewer_plus/model_viewer_plus.dart';
import 'package:url_launcher/url_launcher.dart';

class Model3DView extends StatefulWidget {
  final String title;
  final String? glbUrl;     // GLB para Web/Android
  final String? usdzUrl;    // USDZ para iOS Quick Look
  final String? posterUrl;  // Póster opcional

  const Model3DView({
    super.key,
    required this.title,
    this.glbUrl,
    this.usdzUrl,
    this.posterUrl,
  });

  @override
  State<Model3DView> createState() => _Model3DViewState();
}

class _Model3DViewState extends State<Model3DView> {
  bool get _hasAnySrc =>
      (widget.glbUrl != null && widget.glbUrl!.isNotEmpty) ||
      (widget.usdzUrl != null && widget.usdzUrl!.isNotEmpty);

  @override
  void initState() {
    super.initState();
    // UI sin barras invasivas (no full immersive para mantener back)
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  }

  @override
  void dispose() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  Future<void> _openNativeAR() async {
    // Si hay USDZ y es iOS -> Quick Look
    if (Platform.isIOS && (widget.usdzUrl?.isNotEmpty ?? false)) {
      final uri = Uri.parse(widget.usdzUrl!);
      if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        _toast('No se pudo abrir Quick Look.');
      }
      return;
    }

    // Android -> Scene Viewer intent
    if (Platform.isAndroid && (widget.glbUrl?.isNotEmpty ?? false)) {
      final title = Uri.encodeComponent(widget.title);
      final file = Uri.encodeComponent(widget.glbUrl!);

      // ar_preferred intenta abrir directamente modo AR si el dispositivo lo soporta
      final url =
          'https://arvr.google.com/scene-viewer/1.0?file=$file&mode=ar_preferred&title=$title';
      final uri = Uri.parse(url);

      if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        _toast('No se pudo abrir Scene Viewer.');
      }
      return;
    }

    _toast('No hay fuente compatible para AR.');
  }

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).padding.bottom;

    return Scaffold(
      backgroundColor: const Color(0xFF0A0F1D),
      appBar: AppBar(
        title: Text(widget.title),
        backgroundColor: const Color(0xFF0A0F1D),
        surfaceTintColor: Colors.transparent,
        actions: [
          if (Platform.isIOS && (widget.usdzUrl?.isNotEmpty ?? false))
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.white24),
                  ),
                  child: const Text('Quick Look', style: TextStyle(color: Colors.white)),
                ),
              ),
            ),
        ],
      ),
      body: !_hasAnySrc
          ? const _EmptyState(message: 'Sin URLs de modelo 3D')
          : SafeArea(
              bottom: true,
              top: false,
              child: Stack(
                children: [
                  // Visor 3D (subimos el encuadre y cerramos un poco el FOV)
                  Padding(
                    // deja un margen inferior adicional si no hay inset (botones del sistema)
                    padding: EdgeInsets.only(bottom: bottomInset > 0 ? 0 : 10),
                    child: Container(
                      color: Colors.black,
                      child: ModelViewer(
                        src: widget.glbUrl ?? '',  // GLB (Web/Android)
                        iosSrc: widget.usdzUrl,    // USDZ (iOS Quick Look)
                        poster: widget.posterUrl,  // opcional
                        alt: 'Modelo 3D',
                        backgroundColor: Colors.black,
                        cameraControls: true,
                        autoRotate: true,

                        // 👇 Ajustes de encuadre (como pediste)
                        cameraTarget: '0m 0.08m 0m',  // sube un poco el centro
                        cameraOrbit: 'auto 70deg auto',
                        fieldOfView: '32deg',         // un poco más cerca que 35deg

                        // 👇 AR embebida (también queda el botón del visor)
                        ar: true,
                        arModes: const ['scene-viewer', 'webxr', 'quick-look'],
                        // arPlacement: 'floor',
                        // arScale: 'fixed',
                      ),
                    ),
                  ),

                  // Tarjeta flotante con tips (más arriba para no tapar)
                  Positioned(
                    left: 16,
                    right: 16,
                    bottom: 24 + bottomInset, // 👈 subimos un poco más
                    child: _FloatingTips(
                      child: Row(
                        children: const [
                          Icon(Icons.touch_app, color: Colors.white, size: 18),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Gira con un dedo, zoom con dos. '
                              'Pulsa “AR” para ver el producto en tu espacio.',
                              style: TextStyle(color: Colors.white70),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Botón flotante "Ver en AR" (abre Scene Viewer/Quick Look nativo)
// Lo colocamos a la IZQUIERDA del botón de cubo interno de <model-viewer>
Positioned(
  // El botón de cubo del webcomponent suele estar en bottom-right con ~16px de margen
  // y ~56-64px de ancho. Dejamos ~96px de separación para quedar a su izquierda.
  right: 70,
  // Un poco más arriba para que no choque con gestos/barras inferiores
  bottom: bottomInset - 40,
  child: FloatingActionButton.extended(
    backgroundColor: Colors.white.withOpacity(0.12),
    foregroundColor: Colors.white,
    onPressed: _openNativeAR,
    icon: const Icon(Icons.view_in_ar),
    label: const Text('Ver en AR'),
  ),
),

                ],
              ),
            ),
    );
  }
}

/* ---- UI helpers ---- */
class _EmptyState extends StatelessWidget {
  final String message;
  const _EmptyState({required this.message});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.view_in_ar_outlined, size: 56, color: Colors.white24),
        const SizedBox(height: 12),
        Text(message, style: const TextStyle(color: Colors.white54)),
      ]),
    );
  }
}

class _FloatingTips extends StatelessWidget {
  final Widget child;
  const _FloatingTips({required this.child});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.6),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white24),
        boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 10, offset: Offset(0, 6))],
      ),
      child: Padding(padding: const EdgeInsets.all(12), child: child),
    );
  }
}
