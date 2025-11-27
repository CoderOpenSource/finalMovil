import 'package:flutter/material.dart';
import '../../models/course_brief.dart';

class CoursesSection extends StatelessWidget {
  final String title;
  final List<CourseBrief> courses;
  final void Function(CourseBrief) onTap;

  /// Opcional: sobreescribe el mapa instrumento→url si quieres pasar tus propias urls.
  final Map<String, String>? imageUrlsByInstrument;

  const CoursesSection({
    super.key,
    required this.title,
    required this.courses,
    required this.onTap,
    this.imageUrlsByInstrument,
  });

  @override
  Widget build(BuildContext context) {
    if (courses.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(title, style: Theme.of(context).textTheme.titleLarge),
            const Spacer(),
            TextButton(onPressed: () {}, child: const Text('Ver catálogo')),
          ],
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 180,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: courses.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (context, i) => _CourseCard(
              course: courses[i],
              onTap: onTap,
              imageUrlsByInstrument: imageUrlsByInstrument,
            ),
          ),
        ),
      ],
    );
  }
}

class _CourseCard extends StatelessWidget {
  final CourseBrief course;
  final void Function(CourseBrief) onTap;
  final Map<String, String>? imageUrlsByInstrument;

  const _CourseCard({
    required this.course,
    required this.onTap,
    this.imageUrlsByInstrument,
  });

  @override
  Widget build(BuildContext context) {
    final url = _urlByInstrument(course.instrument, imageUrlsByInstrument);

    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => onTap(course),
      child: Ink(
        width: 220,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white10),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Imagen remota con fallback
              if (url != null && url.isNotEmpty)
                Image.network(
                  url,
                  fit: BoxFit.cover,
                  loadingBuilder: (c, child, progress) {
                    if (progress == null) return child;
                    return Container(color: Colors.white10);
                  },
                  errorBuilder: (c, err, st) => _fallbackBg(),
                )
              else
                _fallbackBg(),

              // Overlay oscuro para legibilidad
              Container(color: Colors.black.withOpacity(0.35)),

              // Contenido
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(course.instrument, style: const TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text(course.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                    const Spacer(),
                    Row(
                      children: [
                        _Pill(text: course.levelLabel),
                        const SizedBox(width: 8),
                        _Pill(text: '${course.durationMin} min'),
                        const Spacer(),
                        const Icon(Icons.chevron_right),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // —— helpers ——

  /// Normaliza el nombre (lowercase, sin tildes) y busca url por instrumento.
  String? _urlByInstrument(String instrument, Map<String, String>? override) {
    final norm = _normalize(instrument);

    // 1) si pasaste un mapa externo, úsalo primero (keys normalizadas!)
    if (override != null) {
      final hit = override[_normalizeKey(norm)];
      if (hit != null) return hit;
    }

    // 2) mapa por defecto (incluye tus URLs Cloudinary)
    const defaults = {
      'violin':
          'https://res.cloudinary.com/dkpuiyovk/image/upload/v1759523099/pngwing.com_8_biwrac.png',
      // aceptamos "guitarra" y el typo "guitaara" con contains('guit')
      'guitarra':
          'https://res.cloudinary.com/dkpuiyovk/image/upload/v1759523098/pngwing.com_7_a7qzrb.png',
      'piano':
          'https://res.cloudinary.com/dkpuiyovk/image/upload/v1759523101/pngwing.com_6_yb5zru.png',
    };

    if (norm.contains('guit')) return defaults['guitarra'];
    if (norm.contains('violin')) return defaults['violin'];
    if (norm.contains('piano')) return defaults['piano'];

    return null; // sin match → usa fallback
  }

  String _normalize(String s) {
    final lower = s.toLowerCase();
    // quita tildes más comunes (rápido y suficiente aquí)
    return lower
        .replaceAll('á', 'a')
        .replaceAll('é', 'e')
        .replaceAll('í', 'i')
        .replaceAll('ó', 'o')
        .replaceAll('ú', 'u')
        .replaceAll('ü', 'u')
        .replaceAll('ñ', 'n')
        .trim();
  }

  String _normalizeKey(String s) {
    // usa primera palabra representativa como key simple
    if (s.contains('guit')) return 'guitarra';
    if (s.contains('violin')) return 'violin';
    if (s.contains('piano')) return 'piano';
    return s;
  }

  Widget _fallbackBg() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF2A2140), Color(0xFF130C22)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  final String text;
  const _Pill({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white12,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white24),
      ),
      child: Text(text, style: const TextStyle(fontSize: 12)),
    );
  }
}
