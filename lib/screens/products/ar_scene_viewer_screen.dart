// lib/screens/products/ar_scene_viewer_screen.dart
import 'dart:io' show Platform;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:model_viewer_plus/model_viewer_plus.dart';

class ARSceneViewerScreen extends StatefulWidget {
  final String title;
  final String glbUrl;      // Android
  final String? usdzUrl;    // iOS
  final String? posterUrl;  // opcional

  const ARSceneViewerScreen({
    super.key,
    required this.title,
    required this.glbUrl,
    this.usdzUrl,
    this.posterUrl,
  });

  @override
  State<ARSceneViewerScreen> createState() => _ARSceneViewerScreenState();
}

class _ARSceneViewerScreenState extends State<ARSceneViewerScreen> {
  // (Opcional) modo inmersivo para que no tapen botones del sistema
  @override
  void initState() {
    super.initState();
    // Puedes comentar esto si no quieres modo inmersivo
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    // Para ocultar aún más barras: SystemUiMode.immersiveSticky
  }

  @override
  void dispose() {
    // Restaurar UI del sistema al salir
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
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
      ),
      body: SafeArea( // <- evita que lo de abajo tape el visor
        bottom: true,
        top: false,
        child: Padding(
          // deja un pequeño margen inferior adicional
          padding: EdgeInsets.only(bottom: bottomInset > 0 ? 0 : 8),
          child: ModelViewer(
            // Fuentes del modelo
            src: widget.glbUrl,     // GLB público (HTTPS)
            iosSrc: widget.usdzUrl, // USDZ para iOS (si tienes)
            poster: widget.posterUrl,

            // Apariencia
            alt: 'Modelo 3D',
            backgroundColor: const Color(0xFF0A0F1D),
            cameraControls: true,
            autoRotate: true,

            // 👇 AR (Scene Viewer / Quick Look)
            ar: true,
            arModes: const ['scene-viewer', 'webxr', 'quick-look'],
            // arPlacement: 'floor', // puedes probar 'wall' si el modelo es vertical
            // arScale: 'fixed',     // si no quieres que el usuario cambie la escala en AR

            // 👇 Enfoque de cámara (sube un poco el target y eleva la cámara)
            // - cameraTarget mueve el “punto de interés” del encuadre
            // - cameraOrbit define distancia/altura/ángulo de la cámara (theta phi radius)
            cameraTarget: '0m 0.05m 0m',        // levanta el centro ~5cm
            cameraOrbit: 'auto 70deg auto',     // inclina la cámara (phi ~70°)
            // También puedes ajustar límites:
            // minCameraOrbit: 'auto 35deg auto',
            // maxCameraOrbit: 'auto 90deg auto',

            // Campo de visión (más cerrado = modelo más grande en pantalla)
            fieldOfView: '35deg',               // por defecto ~45deg; 35 lo acerca un poco

            // Gestos
            // touchAction: TouchAction.panY,   // Útil si quieres pan vertical más suave
            // disableZoom: false,              // por si quieres fijar o no el zoom
          ),
        ),
      ),
    );
  }
}
