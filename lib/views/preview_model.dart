import 'package:flutter/material.dart';
import 'package:model_viewer_plus/model_viewer_plus.dart';
import 'package:vector_math/vector_math_64.dart' as vm;

// ===== AR FLUTTER PLUGIN (versión con addAnchor) =====

// IMPORTS EXPLÍCITOS (evitan "undefined class" según versión)
// ahora
import 'package:ar_flutter_plugin_2/ar_flutter_plugin.dart';

// si usas imports explícitos:
import 'package:ar_flutter_plugin_2/managers/ar_session_manager.dart';
import 'package:ar_flutter_plugin_2/managers/ar_object_manager.dart';
import 'package:ar_flutter_plugin_2/managers/ar_anchor_manager.dart';
import 'package:ar_flutter_plugin_2/managers/ar_location_manager.dart';
import 'package:ar_flutter_plugin_2/datatypes/config_planedetection.dart';
import 'package:ar_flutter_plugin_2/datatypes/node_types.dart';
import 'package:ar_flutter_plugin_2/models/ar_node.dart';
import 'package:ar_flutter_plugin_2/models/ar_anchor.dart';

const glbUrl =
    'https://res.cloudinary.com/dkpuiyovk/image/upload/v1759695707/Cloudinary%203D/models/mac_w3zfle.glb';

class ARPreviewView extends StatefulWidget {
  const ARPreviewView({super.key});
  @override
  State<ARPreviewView> createState() => _ARPreviewViewState();
}

class _ARPreviewViewState extends State<ARPreviewView>
    with TickerProviderStateMixin {
  late final TabController _tab;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Preview 3D / AR (Android)'),
        bottom: TabBar(
          controller: _tab,
          tabs: const [
            Tab(icon: Icon(Icons.explore), text: 'Visor 3D'),
            Tab(icon: Icon(Icons.camera), text: 'AR nativo'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tab,
        children: const [
          _ModelViewerTab(),
          _ARTab(),
        ],
      ),
    );
  }
}

/* ---------- TAB 1: VISOR 3D (Scene Viewer en Android) ---------- */
class _ModelViewerTab extends StatelessWidget {
  const _ModelViewerTab();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black,
      child: ModelViewer(
        src: glbUrl,
        alt: 'Modelo GLB',
        backgroundColor: Colors.black,
        cameraControls: true,
        autoRotate: true,
        ar: true, // Android: habilita AR (Scene Viewer)
        arModes: const ['scene-viewer', 'webxr'],
      ),
    );
  }
}
/* ---------- TAB 2: AR NATIVO (Android) ---------- */
class _ARTab extends StatefulWidget {
  const _ARTab();
  @override
  State<_ARTab> createState() => _ARTabState();
}

class _ARTabState extends State<_ARTab> {
  ARSessionManager? _session;
  ARObjectManager? _objects;
  ARAnchorManager? _anchors;
  ARLocationManager? _location;

  ARAnchor? _anchor;        // guardamos el último ancla
  ARNode? _node;
  String? _status;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        ARView(
          planeDetectionConfig: PlaneDetectionConfig.horizontalAndVertical,
          onARViewCreated: (
            ARSessionManager s,
            ARObjectManager o,
            ARAnchorManager a,
            ARLocationManager l,   // si tu build pide 3, quita este y el arg del callback
          ) async {
            _session  = s;
            _objects  = o;
            _anchors  = a;
            _location = l;

            // Tu rama usa onInitialize (no setupSession)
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

  // ⬇️ handler SIN genérico; casteamos dentro para evitar el choque de typedef
  Future<void> _onPlaneTap(List hits) async {
    if (hits.isEmpty) return;

    // La mayoría de ramas exponen 'worldTransform' en el primer hit
    final dynamic hit = hits.first;
    final planeAnchor = ARPlaneAnchor(transformation: hit.worldTransform);

    // 1) Crear ancla
    final bool added = (await _anchors!.addAnchor(planeAnchor)) ?? false;
    if (added != true) {
      setState(() => _status = 'No se pudo crear el ancla');
      return;
    }
    _anchor = planeAnchor;

    // 2) Crear nodo y agregarlo al ancla
    final node = ARNode(
      type: NodeType.webGLB,
      uri: glbUrl,
      scale: vm.Vector3(0.5, 0.5, 0.5),
      position: vm.Vector3.zero(),
      rotation: vm.Vector4(0, 1, 0, 0),
    );

    final bool nodeOk = (await _objects!.addNode(node, planeAnchor: planeAnchor)) ?? false;
    if (nodeOk != true) {
      await _anchors!.removeAnchor(planeAnchor);
      _anchor = null;
      setState(() => _status = 'No se pudo agregar el modelo');
      return;
    }

    _node = node;
    setState(() => _status = 'Modelo colocado. Arrástralo/rotalo con gestos.');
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
