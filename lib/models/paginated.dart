class Paginated<T> {
  final int count;
  final String? next;
  final String? previous;
  final List<T> results;

  const Paginated({
    required this.count,
    required this.results,
    this.next,
    this.previous,
  });

  int? get pageSize {
    // DRF no devuelve page_size directo; si quieres, pásalo aparte.
    // Aquí podrías inferir por results.length en primera página.
    return results.length == 0 ? null : results.length;
  }

  int? get totalPages {
    if (pageSize == null || pageSize == 0) return null;
    return (count / pageSize!).ceil();
  }
}
