// lib/screens/products/ar_native_view.dart
import 'dart:io' show Platform;
import 'package:flutter/material.dart';
import 'package:vector_math/vector_math_64.dart' as vm;

// AR nativa (Android)
import 'package:ar_flutter_plugin_2/ar_flutter_plugin.dart';
import 'package:ar_flutter_plugin_2/managers/ar_session_manager.dart';
import 'package:ar_flutter_plugin_2/managers/ar_object_manager.dart';
import 'package:ar_flutter_plugin_2/managers/ar_anchor_manager.dart';
import 'package:ar_flutter_plugin_2/managers/ar_location_manager.dart';
import 'package:ar_flutter_plugin_2/datatypes/config_planedetection.dart';
import 'package:ar_flutter_plugin_2/datatypes/node_types.dart';
import 'package:ar_flutter_plugin_2/models/ar_node.dart';
import 'package:ar_flutter_plugin_2/models/ar_anchor.dart';

class ARNativeView extends StatefulWidget {
  final String title;
  final String glbUrl;
  
  const ARNativeView({super.key, required this.title, required this.glbUrl});

  @override
  State<ARNativeView> createState() => _ARNativeViewState();
}

class _ARNativeViewState extends State<ARNativeView> {
  ARSessionManager? _session;
  ARObjectManager? _objects;
  ARAnchorManager? _anchors;
  ARLocationManager? _location;

  ARPlaneAnchor?  _anchor;
  ARNode? _node;

  String? _status;
  bool _initialized = false; // evita doble init del plugin
  bool _placing = false;     // evita taps concurrentes

  // Escala ajustable
  double _scale = 0.5;

  @override
  void dispose() {
    // Muchas versiones del plugin exponen onDispose() (no dispose()).
    // Usamos try/catch por si tu build usa otros nombres.
   
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!Platform.isAndroid) {
      return Scaffold(
        backgroundColor: const Color(0xFF0A0F1D),
        appBar: AppBar(
          title: Text(widget.title),
          backgroundColor: const Color(0xFF0A0F1D),
          surfaceTintColor: Colors.transparent,
        ),
        body: const Center(
          child: Text(
            'La AR nativa está disponible en Android.',
            style: TextStyle(color: Colors.white70),
          ),
        ),
      );
    }

    return WillPopScope(
      onWillPop: () async {
        await _clearAll();
        return true;
      },
      child: Scaffold(
        backgroundColor: const Color(0xFF0A0F1D),
        appBar: AppBar(
          title: Text(widget.title),
          backgroundColor: const Color(0xFF0A0F1D),
          surfaceTintColor: Colors.transparent,
          actions: [
            IconButton(
              tooltip: 'Planos (no soportado en esta versión)',
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'El toggle de planos no está disponible en esta versión del plugin.',
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.layers_outlined),
            ),
          ],
        ),
        body: Stack(
          children: [
            ARView(
              planeDetectionConfig: PlaneDetectionConfig.horizontalAndVertical,
              onARViewCreated: (
                ARSessionManager s,
                ARObjectManager o,
                ARAnchorManager a,
                ARLocationManager l,
              ) async {
                if (_initialized) return;
                _initialized = true;

                _session = s;
                _objects = o;
                _anchors = a;
                _location = l;

                try {
                  await _session!.onInitialize(
                    showFeaturePoints: false,
                    showPlanes: true,
                    customPlaneTexturePath: null,
                    showWorldOrigin: false,
                    handleTaps: true,
                    handlePans: true,
                    handleRotation: true,
                  );
                  await _objects!.onInitialize();

                  _session!.onPlaneOrPointTap = _onPlaneTap;
                  setState(() => _status = 'Toca un plano para colocar el modelo');
                } catch (e) {
                  setState(() => _status = 'Error inicializando AR: $e');
                }
              },
            ),

            if (_status != null)
              Positioned(
                left: 12,
                right: 12,
                bottom: 16 + 48, // espacio para el slider
                child: _StatusBar(text: _status!),
              ),

            // Slider de escala (sin updateNode; hacemos remove & re-add)
            Positioned(
              left: 12,
              right: 12,
              bottom: 120,
              child: _BottomCard(
                child: Row(
                  children: [
                    const Icon(Icons.aspect_ratio, color: Colors.white70, size: 18),
                    const SizedBox(width: 8),
                    const Text('Escala', style: TextStyle(color: Colors.white70)),
                    Expanded(
                      child: Slider(
                        value: _scale,
                        min: 0.1,
                        max: 1.5,
                        divisions: 14,
                        label: _scale.toStringAsFixed(2),
                        onChanged: (v) async {
                          setState(() => _scale = v);
                          if (_node != null && _anchor != null) {
                            // Algunas versiones no tienen updateNode -> recreamos el nodo
                            final oldAnchor = _anchor!;
                            final oldUri = widget.glbUrl;

                            // quitamos el nodo actual
                            try { await _objects?.removeNode(_node!); } catch (_) {}
                            _node = null;

                            // creamos uno nuevo con la nueva escala
                            final newNode = ARNode(
                              type: NodeType.webGLB,
                              uri: oldUri,
                              scale: vm.Vector3(_scale, _scale, _scale),
                              position: vm.Vector3.zero(),
                              rotation: vm.Vector4(0, 1, 0, 0),
                            );
                            final ok = await _objects!.addNode(newNode, planeAnchor: oldAnchor) ?? false;
                            if (ok) {
                              _node = newNode;
                            } else {
                              setState(() => _status = 'No se pudo actualizar la escala');
                            }
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Botón Limpiar
            Positioned(
              right: 16,
              top: 16,
              child: FloatingActionButton.extended(
                backgroundColor: Colors.white.withOpacity(0.1),
                foregroundColor: Colors.white,
                onPressed: _clearAll,
                icon: const Icon(Icons.delete_forever),
                label: const Text('Limpiar'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _onPlaneTap(List hits) async {
    if (_placing) return;
    _placing = true;

    try {
      if (hits.isEmpty) return;
      if (widget.glbUrl.isEmpty) {
        setState(() => _status = 'Sin GLB para colocar');
        return;
      }

      // elimina anteriores si existen (evita duplicados)
      if (_node != null) {
        try { await _objects?.removeNode(_node!); } catch (_) {}
        _node = null;
      }
      if (_anchor != null) {
        try { await _anchors?.removeAnchor(_anchor!); } catch (_) {}
        _anchor = null;
      }

      final dynamic hit = hits.first;
      final planeAnchor = ARPlaneAnchor(transformation: hit.worldTransform);

      final added = await _anchors!.addAnchor(planeAnchor) ?? false;
      if (!added) {
        setState(() => _status = 'No se pudo crear el ancla');
        return;
      }
      _anchor = planeAnchor;

      final node = ARNode(
        type: NodeType.webGLB,
        uri: widget.glbUrl,
        scale: vm.Vector3(_scale, _scale, _scale),
        position: vm.Vector3.zero(),
        rotation: vm.Vector4(0, 1, 0, 0),
      );

      final ok = await _objects!.addNode(node, planeAnchor: planeAnchor) ?? false;
      if (!ok) {
        try { await _anchors!.removeAnchor(planeAnchor); } catch (_) {}
        _anchor = null;
        setState(() => _status = 'No se pudo agregar el modelo');
        return;
      }

      _node = node;
      setState(() => _status = 'Modelo colocado. Usa gestos para mover/rotar.');
    } catch (e) {
      setState(() => _status = 'Error al colocar: $e');
    } finally {
      _placing = false;
    }
  }

  Future<void> _clearAll() async {
    try {
      if (_node != null) {
        await _objects?.removeNode(_node!);
        _node = null;
      }
      if (_anchor != null) {
        await _anchors?.removeAnchor(_anchor!);
        _anchor = null;
      }
      setState(() => _status = 'Escena limpia. Toca un plano para colocar el modelo');
    } catch (e) {
      setState(() => _status = 'Error al limpiar: $e');
    }
  }
}

/* ---- UI helpers ---- */
class _StatusBar extends StatelessWidget {
  final String text;
  const _StatusBar({required this.text});
  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.65),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white24),
        boxShadow: const [
          BoxShadow(color: Colors.black54, blurRadius: 10, offset: Offset(0, 6))
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Text(text, style: const TextStyle(color: Colors.white)),
      ),
    );
  }
}

class _BottomCard extends StatelessWidget {
  final Widget child;
  const _BottomCard({required this.child});
  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.55),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white24),
        boxShadow: const [
          BoxShadow(color: Colors.black45, blurRadius: 10, offset: Offset(0, 6))
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: child,
      ),
    );
  }
}
