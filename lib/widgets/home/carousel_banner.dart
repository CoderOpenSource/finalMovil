import 'dart:async';
import 'package:flutter/material.dart';

class CarouselBanner extends StatefulWidget {
  // ==== API 1 (compatible con tu versión): widgets directos ====
  const CarouselBanner({
    super.key,
    required this.slides,
    this.autoPlay = const Duration(seconds: 5),
    this.height = 160,
    this.borderRadius,
    this.viewportFraction = 0.92,
    this.onTapSlide,
  }) : imageUrls = null;

  // ==== API 2: constructor para imágenes ====
  const CarouselBanner.images({
    super.key,
    required this.imageUrls,
    this.autoPlay = const Duration(seconds: 5),
    this.height = 160,
    this.borderRadius,
    this.viewportFraction = 0.92,
    this.onTapSlide,
  }) : slides = const [];

  // Original
  final List<Widget> slides;

  // Nuevo
  final List<String>? imageUrls;

  final Duration autoPlay;
  final double height;
  final BorderRadius? borderRadius;
  final double viewportFraction;
  final void Function(int index)? onTapSlide;

  @override
  State<CarouselBanner> createState() => _CarouselBannerState();
}

class _CarouselBannerState extends State<CarouselBanner> {
  late final PageController _controller;
  int _index = 0;
  Timer? _timer;
  bool _userDragging = false;

  List<Widget> get _items {
    if (widget.imageUrls != null) {
      return widget.imageUrls!.map((url) => _ImageSlide(url: url)).toList();
    }
    return widget.slides;
  }

  @override
  void initState() {
    super.initState();
    _controller = PageController(viewportFraction: widget.viewportFraction);
    _startAuto();
  }

  void _startAuto() {
    _timer?.cancel();
    final count = _items.length;
    if (count <= 1) return;
    _timer = Timer.periodic(widget.autoPlay, (_) {
      if (!mounted || _userDragging) return;
      final next = (_index + 1) % count;
      _controller.animateToPage(
        next,
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeOutCubic,
      );
    });
  }

  @override
  void didUpdateWidget(covariant CarouselBanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.autoPlay != widget.autoPlay ||
        oldWidget.imageUrls != widget.imageUrls ||
        oldWidget.slides.length != widget.slides.length) {
      _startAuto();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final br = widget.borderRadius ?? BorderRadius.circular(16);
    final items = _items;

    if (items.isEmpty) {
      return _EmptyBox(height: widget.height, borderRadius: br);
    }

    return Column(
      children: [
        SizedBox(
          height: widget.height,
          child: Listener(
            onPointerDown: (_) => _userDragging = true,
            onPointerUp: (_) => _userDragging = false,
            child: ClipRRect(
              borderRadius: br,
              child: PageView.builder(
                controller: _controller,
                itemCount: items.length,
                onPageChanged: (i) => setState(() => _index = i),
                itemBuilder: (_, i) {
                  return AnimatedBuilder(
                    animation: _controller,
                    builder: (context, child) {
                      double t = 1.0;
                      if (_controller.position.haveDimensions) {
                        final p = _controller.page ?? _controller.initialPage.toDouble();
                        t = (1 - (p - i).abs() * 0.08).clamp(0.92, 1.0);
                      }
                      return Transform.scale(
                        scale: t,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => widget.onTapSlide?.call(i),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            child: child,
                          ),
                        ),
                      );
                    },
                    child: items[i],
                  );
                },
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        _Dots(count: items.length, index: _index),
      ],
    );
  }
}

class _Dots extends StatelessWidget {
  const _Dots({required this.count, required this.index});
  final int count;
  final int index;

  @override
  Widget build(BuildContext context) {
    if (count <= 1) return const SizedBox.shrink();
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(count, (i) {
        final active = i == index;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          margin: const EdgeInsets.symmetric(horizontal: 4),
          height: 6,
          width: active ? 22 : 8,
          decoration: BoxDecoration(
            color: active
                ? Colors.white
                : Colors.white30,
            borderRadius: BorderRadius.circular(6),
          ),
        );
      }),
    );
  }
}

class _EmptyBox extends StatelessWidget {
  const _EmptyBox({required this.height, required this.borderRadius});
  final double height;
  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: const Color(0xFF0F172A).withOpacity(0.4),
          borderRadius: borderRadius,
        ),
        child: const Center(
          child: Text('Sin banners', style: TextStyle(color: Colors.white54)),
        ),
      ),
    );
  }
}

class _ImageSlide extends StatelessWidget {
  const _ImageSlide({required this.url});
  final String url;

  bool get _isAsset => url.startsWith('assets/') || url.startsWith('packages/');

  @override
  Widget build(BuildContext context) {
    Widget image;
    if (_isAsset) {
      image = Image.asset(url, fit: BoxFit.cover);
    } else {
      image = Image.network(
        url,
        fit: BoxFit.cover,
        loadingBuilder: (c, child, progress) {
          if (progress == null) return child;
          return Container(
            color: const Color(0xFF0F172A),
            child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
          );
        },
        errorBuilder: (c, e, s) => Container(
          color: const Color(0xFF0F172A),
          child: const Center(child: Icon(Icons.broken_image, color: Colors.white54)),
        ),
      );
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        image,
        // Gradiente suave inferior (por si luego superpones texto/CTA)
        Align(
          alignment: Alignment.bottomCenter,
          child: IgnorePointer(
            child: Container(
              height: 56,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment(0, 1),
                  end: Alignment(0, -0.2),
                  colors: [Colors.black45, Colors.transparent],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
