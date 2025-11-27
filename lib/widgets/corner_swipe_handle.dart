import 'package:flutter/material.dart';

class CornerSwipeHandle extends StatefulWidget {
  final VoidCallback onSwipeLeft;
  final VoidCallback onSwipeRight;
  final double threshold;   // distancia necesaria para disparar cambio
  final double radius;      // tamaño del circulito

  const CornerSwipeHandle({
    super.key,
    required this.onSwipeLeft,
    required this.onSwipeRight,
    this.threshold = 80,
    this.radius = 28,
  });

  @override
  State<CornerSwipeHandle> createState() => _CornerSwipeHandleState();
}

class _CornerSwipeHandleState extends State<CornerSwipeHandle> with SingleTickerProviderStateMixin {
  late AnimationController _anim;
  Offset _delta = Offset.zero; // desplazamiento desde el centro

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(vsync: this, duration: const Duration(milliseconds: 180))
      ..addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  void _springBack() async {
    // anima de vuelta a (0,0)
    final begin = _delta;
    final tween = Tween<Offset>(begin: begin, end: Offset.zero).animate(CurvedAnimation(
      parent: _anim,
      curve: Curves.easeOutCubic,
    ));
    _anim.reset();
    _anim.addListener(() {
      setState(() {
        _delta = tween.value;
      });
    });
    await _anim.forward();
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.radius;

    return GestureDetector(
      onPanUpdate: (d) {
        setState(() {
          // solo nos importa el eje X para cambio de página; limita Y para sensación de “agarre”
          final dx = (_delta.dx + d.delta.dx).clamp(-180.0, 180.0);
          final dy = (_delta.dy + d.delta.dy).clamp(-30.0, 30.0);
          _delta = Offset(dx, dy);
        });
      },
      onPanEnd: (_) {
        final dx = _delta.dx;
        if (dx <= -widget.threshold) {
          widget.onSwipeLeft();
        } else if (dx >= widget.threshold) {
          widget.onSwipeRight();
        }
        _springBack();
      },
      child: Transform.translate(
        offset: _delta,
        child: Container(
          width: r * 2,
          height: r * 2,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(r),
            color: Theme.of(context).colorScheme.surface.withOpacity(0.75),
            boxShadow: const [BoxShadow(blurRadius: 10, offset: Offset(0, 3), color: Colors.black38)],
            border: Border.all(color: Colors.white24),
          ),
          child: Center(
            child: Icon(Icons.drag_indicator, size: r, color: Colors.white70),
          ),
        ),
      ),
    );
  }
}
