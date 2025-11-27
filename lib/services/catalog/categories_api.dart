import 'dart:async';
import '../core/api_client.dart';

/// ===== Models =====

class Category {
  final int id;
  final String nombre;
  final String? descripcion;
  final bool estado;
  final String? fotoPerfilUrl;
  final List<Subcategory> subcategorias;

  Category({
    required this.id,
    required this.nombre,
    required this.estado,
    this.descripcion,
    this.fotoPerfilUrl,
    this.subcategorias = const [],
  });

  factory Category.fromJson(Map<String, dynamic> j) => Category(
        id: j['id'],
        nombre: j['nombre'] ?? '',
        descripcion: j['descripcion'],
        estado: j['estado'] ?? true,
        fotoPerfilUrl: j['foto_perfil_url'],
        // Nota: el serializer actual NO incluye subcategorias anidadas.
        // Si algún día las incluyes, puedes mapearlas aquí:
        subcategorias: (j['subcategorias'] is List)
            ? (j['subcategorias'] as List)
                .map((x) => Subcategory.fromJson(x))
                .toList()
            : const [],
      );

  Category copyWith({List<Subcategory>? subcategorias}) => Category(
        id: id,
        nombre: nombre,
        estado: estado,
        descripcion: descripcion,
        fotoPerfilUrl: fotoPerfilUrl,
        subcategorias: subcategorias ?? this.subcategorias,
      );
}

class Subcategory {
  final int id;
  final String nombre;
  final String? descripcion;
  final bool estado;
  final String? fotoPerfilUrl;
  final int categoriaId;

  Subcategory({
    required this.id,
    required this.nombre,
    required this.categoriaId,
    required this.estado,
    this.descripcion,
    this.fotoPerfilUrl,
  });

  factory Subcategory.fromJson(Map<String, dynamic> j) => Subcategory(
        id: j['id'],
        nombre: j['nombre'] ?? '',
        descripcion: j['descripcion'],
        estado: j['estado'] ?? true,
        fotoPerfilUrl: j['foto_perfil_url'],
        categoriaId: (j['categoria'] is int)
            ? j['categoria']
            : (j['categoria']?['id'] ?? 0),
      );
}

/// Paginación genérica (si DRF la aplica sobre categorías/subcategorías)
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
}

/// ===== API =====

class CategoriesApi {
  const CategoriesApi();

  /// Lista de categorías (paginadas si aplica)
  Future<Paginated<Category>> listCategories({
    int page = 1,
    int pageSize = 50,
    bool? estado, // true = activas; null = todas (si el back lo soporta)
  }) async {
    final query = <String, String>{
      'page': '$page',
      'page_size': '$pageSize',
      if (estado != null) 'estado': estado ? '1' : '0',
    };

    final data = await api.get('/categorias/', query: query);
    final results = (data is Map && data['results'] is List)
        ? (data['results'] as List)
        : (data is List ? data : const <dynamic>[]);

    final cats = results.map((e) => Category.fromJson(e)).toList();
    return Paginated<Category>(
      count: (data is Map && data['count'] != null) ? data['count'] : cats.length,
      next: (data is Map) ? data['next'] : null,
      previous: (data is Map) ? data['previous'] : null,
      results: cats,
    );
  }

  /// Lista de subcategorías (paginadas si aplica)
  Future<Paginated<Subcategory>> listSubcategories({
    int? categoriaId, // si se pasa, filtra por categoría
    int page = 1,
    int pageSize = 100,
    bool? estado,
  }) async {
    final query = <String, String>{
      'page': '$page',
      'page_size': '$pageSize',
      if (categoriaId != null) 'categoria': '$categoriaId',
      if (estado != null) 'estado': estado ? '1' : '0',
    };

    final data = await api.get('/subcategorias/', query: query);
    final results = (data is Map && data['results'] is List)
        ? (data['results'] as List)
        : (data is List ? data : const <dynamic>[]);

    final subs = results.map((e) => Subcategory.fromJson(e)).toList();
    return Paginated<Subcategory>(
      count: (data is Map && data['count'] != null) ? data['count'] : subs.length,
      next: (data is Map) ? data['next'] : null,
      previous: (data is Map) ? data['previous'] : null,
      results: subs,
    );
  }

  /// Helper: arma un árbol Categoría ➜ Subcategorías en el cliente.
  /// Hace 1 request para categorías y N requests (en paralelo) para subcategorías por cada categoría.
  Future<List<Category>> fetchTree({
    bool? estadoCategorias,
    bool? estadoSubcategorias,
    int catPageSize = 100,
    int subPageSize = 200,
  }) async {
    // 1) Trae TODAS las categorías (paginando si es necesario)
    final allCats = <Category>[];
    String? next;
    int page = 1;

    do {
      final r = await listCategories(
        page: page,
        pageSize: catPageSize,
        estado: estadoCategorias,
      );
      allCats.addAll(r.results);
      next = r.next;
      page++;
    } while (next != null);

    // 2) En paralelo, trae subcategorías por cada categoría
    final futures = allCats.map((c) async {
      final subs = <Subcategory>[];
      String? nextSub;
      int p = 1;
      do {
        final r = await listSubcategories(
          categoriaId: c.id,
          page: p,
          pageSize: subPageSize,
          estado: estadoSubcategorias,
        );
        subs.addAll(r.results);
        nextSub = r.next;
        p++;
      } while (nextSub != null);
      return c.copyWith(subcategorias: subs);
    }).toList();

    return Future.wait(futures);
  }
}

const categoriesApi = CategoriesApi();
