class CourseBrief {
  final int id;
  final String title;
  final String instrument; // p.ej. "Guitarra"
  final String level;      // BEGINNER/INTERMEDIATE/ADVANCED
  final int durationMin;   // sugerida

  const CourseBrief({
    required this.id,
    required this.title,
    required this.instrument,
    required this.level,
    required this.durationMin,
  });

  String get levelLabel {
    switch (level) {
      case 'BEGINNER': return 'Principiante';
      case 'INTERMEDIATE': return 'Intermedio';
      case 'ADVANCED': return 'Avanzado';
      default: return level;
    }
  }
}
