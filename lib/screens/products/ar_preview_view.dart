// lib/screens/products/ar_preview_view.dart
import 'dart:io' show Platform;
import 'package:flutter/material.dart';
import 'package:model_viewer_plus/model_viewer_plus.dart';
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

class ARPreviewView extends StatefulWidget {
  final String title;
  final String? glbUrl;     // Web/Android (Scene Viewer) y AR nativa
  final String? usdzUrl;    // iOS Quick Look
  final String? posterUrl;  // póster opcional para model_viewer_plus
  final int initialTab;     // 0 = Visor 3D, 1 = AR Nativa (si Android)

  const ARPreviewView({
    super.key,
    required this.title,
    this.glbUrl,
    this.usdzUrl,
    this.posterUrl,
    this.initialTab = 0,
  });

  @override
  State<ARPreviewView> createState() => _ARPreviewViewState();
}

class _ARPreviewViewState extends State<ARPreviewView> with TickerProviderStateMixin {
  late final TabController _tab;
  bool get _hasARNative => Platform.isAndroid; // Solo Android
  bool get _hasAnySrc =>
      (widget.glbUrl != null && widget.glbUrl!.isNotEmpty) ||
      (widget.usdzUrl != null && widget.usdzUrl!.isNotEmpty);

  @override
  void initState() {
    super.initState();
    final length = _hasARNative ? 2 : 1;
    final initial = _hasARNative ? widget.initialTab.clamp(0, 1) : 0;
    _tab = TabController(length: length, vsync: this, initialIndex: initial);
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tabs = <Tab>[
      const Tab(icon: Icon(Icons.explore), text: 'Visor 3D'),
      if (_hasARNative) const Tab(icon: Icon(Icons.camera), text: 'AR nativa'),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        bottom: TabBar(controller: _tab, tabs: tabs),
      ),
      backgroundColor: const Color(0xFF0A0F1D),
      body: !_hasAnySrc
          ? const Center(
              child: Text('Sin URLs de modelo 3D', style: TextStyle(color: Colors.white70)),
            )
          : TabBarView(
              controller: _tab,
              children: [
                _ModelViewerTab(
                  glbUrl: widget.glbUrl,
                  usdzUrl: widget.usdzUrl,
                  posterUrl: widget.posterUrl,
                ),
                if (_hasARNative) _ARTab(glbUrl: widget.glbUrl),
              ],
            ),
    );
  }
}

/* ---------- TAB 1: VISOR 3D (model_viewer_plus) ---------- */
class _ModelViewerTab extends StatelessWidget {
  final String? glbUrl;
  final String? usdzUrl;   // Quick Look en iOS
  final String? posterUrl;
  const _ModelViewerTab({this.glbUrl, this.usdzUrl, this.posterUrl});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black,
      child: ModelViewer(
        src: glbUrl!,               // GLB/Web/Android
        iosSrc: usdzUrl,           // USDZ para iOS
        poster: posterUrl,         // opcional
        alt: 'Modelo 3D',
        backgroundColor: Colors.black,
        cameraControls: true,
        autoRotate: true,
        ar: true,                  // Android: Scene Viewer; iOS: Quick Look si hay iosSrc
        arModes: const ['scene-viewer', 'webxr', 'quick-look'],
      ),
    );
  }
}

/* ---------- TAB 2: AR NATIVA (Android) ---------- */
class _ARTab extends StatefulWidget {
  final String? glbUrl;
  const _ARTab({this.glbUrl});

  @override
  State<_ARTab> createState() => _ARTabState();
}

class _ARTabState extends State<_ARTab> {
  ARSessionManager? _session;
  ARObjectManager? _objects;
  ARAnchorManager? _anchors;
  ARLocationManager? _location;

  ARAnchor? _anchor;
  ARNode? _node;
  String? _status;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        ARView(
          planeDetectionConfig: PlaneDetectionConfig.horizontalAndVertical,
          onARViewCreated: (ARSessionManager s, ARObjectManager o, ARAnchorManager a, ARLocationManager l) async {
            _session = s; _objects = o; _anchors = a; _location = l;

            await _session!.onInitialize(
              showFeaturePoints: false,
              showPlanes: true,
              customPlaneTexturePath: null,
              showWorldOrigin: false,
              handleTaps: true,
              handlePans: false,
              handleRotation: false,
            );
            await _objects!.onInitialize();

            _session!.onPlaneOrPointTap = _onPlaneTap;
            setState(() => _status = 'Toca un plano para colocar el modelo');
          },
        ),

        if (_status != null)
          Positioned(
            left: 12, right: 12, bottom: 16,
            child: _StatusBar(text: _status!),
          ),

        Positioned(
          right: 16, top: 16,
          child: FloatingActionButton.extended(
            onPressed: _clearAll,
            icon: const Icon(Icons.delete),
            label: const Text('Limpiar'),
          ),
        ),
      ],
    );
  }

  Future<void> _onPlaneTap(List hits) async {
    if (hits.isEmpty) return;
    if ((widget.glbUrl?.isNotEmpty ?? false) == false) {
      setState(() => _status = 'Sin GLB para colocar');
      return;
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
      uri: widget.glbUrl!,
      scale: vm.Vector3(0.5, 0.5, 0.5),
      position: vm.Vector3.zero(),
      rotation: vm.Vector4(0, 1, 0, 0),
    );

    final nodeOk = await _objects!.addNode(node, planeAnchor: planeAnchor) ?? false;
    if (!nodeOk) {
      await _anchors!.removeAnchor(planeAnchor);
      _anchor = null;
      setState(() => _status = 'No se pudo agregar el modelo');
      return;
    }

    _node = node;
    setState(() => _status = 'Modelo colocado. Usa gestos para mover/rotar.');
  }

  Future<void> _clearAll() async {
    if (_node != null) {
      await _objects?.removeNode(_node!);
      _node = null;
    }
    if (_anchor != null) {
      await _anchors?.removeAnchor(_anchor!);
      _anchor = null;
    }
    setState(() => _status = 'Escena limpia. Toca un plano para colocar el modelo');
  }
}

/* ---- UI helper ---- */
class _StatusBar extends StatelessWidget {
  final String text;
  const _StatusBar({required this.text});
  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(color: Colors.black.withOpacity(0.65), borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Text(text, style: const TextStyle(color: Colors.white)),
      ),
    );
  }
}
