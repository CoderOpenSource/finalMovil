import 'package:flutter/material.dart';
import '../../services/catalog/categories_api.dart'; // tu API de categorías

class ProductsDrawer extends StatefulWidget {
  final int? selectedCategoryId;
  final int? selectedSubcategoryId;
  final void Function(int? categoryId, int? subcategoryId) onApply;
  final VoidCallback onClear;

  const ProductsDrawer({
    super.key,
    required this.selectedCategoryId,
    required this.selectedSubcategoryId,
    required this.onApply,
    required this.onClear,
  });

  @override
  State<ProductsDrawer> createState() => _ProductsDrawerState();
}

class _ProductsDrawerState extends State<ProductsDrawer> {
  late final ValueNotifier<int?> _catCtrl;
  late final ValueNotifier<int?> _subCtrl;

  late Future<List<Category>> _treeFuture;

  static const _logoUrl =
      'https://media0.giphy.com/media/v1.Y2lkPTc5MGI3NjExM3prdHZ4bDdjcXg2N21hajh5cGVyczhncWk5MWtqZ2R6bDNzeTJ0bSZlcD12MV9pbnRlcm5hbF9naWZfYnlfaWQmY3Q9Zw/LpRW2SslqFntZEVOKr/giphy.gif'; // <-- pon tu URL

  @override
  void initState() {
    super.initState();
    _catCtrl = ValueNotifier<int?>(widget.selectedCategoryId);
    _subCtrl = ValueNotifier<int?>(widget.selectedSubcategoryId);

    _treeFuture = categoriesApi.fetchTree(
      estadoCategorias: true,
      estadoSubcategorias: true,
      catPageSize: 100,
      subPageSize: 200,
    );
  }

  @override
  void dispose() {
    _catCtrl.dispose();
    _subCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const bg = Color(0xFF0A0F1D);
    const cyan = Color(0xFF00C2FF);

    final headingStyle = Theme.of(context).textTheme.bodyMedium?.copyWith(
          color: Colors.white,
          fontWeight: FontWeight.w700,
        );
    final itemStyle = Theme.of(context).textTheme.bodyMedium?.copyWith(
          color: Colors.white.withOpacity(0.92),
        );

    return Drawer(
      backgroundColor: bg,
      child: SafeArea(
        child: Theme(
          data: Theme.of(context).copyWith(
            dividerColor: Colors.white12,
            listTileTheme: const ListTileThemeData(textColor: Colors.white, iconColor: Colors.white70),
            expansionTileTheme: const ExpansionTileThemeData(
              textColor: Colors.white,
              collapsedTextColor: Colors.white70,
              iconColor: Colors.white70,
              collapsedIconColor: Colors.white54,
            ),
            radioTheme: RadioThemeData(
              fillColor: MaterialStateProperty.all(cyan),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ===== Header con logo + título =====
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.network(
                        _logoUrl,
                        width: 40,
                        height: 40,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          width: 40,
                          height: 40,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.08),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.image_not_supported, color: Colors.white54, size: 20),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Text(
                      'CELL AR',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 18,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, color: Colors.white12),

              // ===== Título sección =====
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: Text('Categorías', style: headingStyle),
              ),

              // ===== Árbol categorías/subcategorías =====
              Expanded(
                child: FutureBuilder<List<Category>>(
                  future: _treeFuture,
                  builder: (context, snap) {
                    if (snap.connectionState == ConnectionState.waiting) {
                      return const Padding(
                        padding: EdgeInsets.all(16),
                        child: LinearProgressIndicator(),
                      );
                    }
                    if (snap.hasError) {
                      return _DrawerError(
                        message: snap.error.toString(),
                        onRetry: () => setState(() {
                          _treeFuture = categoriesApi.fetchTree(
                            estadoCategorias: true,
                            estadoSubcategorias: true,
                          );
                        }),
                      );
                    }
                    final cats = snap.data ?? const <Category>[];

                    return ValueListenableBuilder<int?>(
                      valueListenable: _catCtrl,
                      builder: (_, catValue, __) {
                        return ListView(
                          padding: const EdgeInsets.only(bottom: 8),
                          children: [
                            _RadioTileDark<int?>(
                              title: 'Todas las categorías',
                              value: null,
                              groupValue: catValue,
                              onChanged: (v) {
                                _catCtrl.value = null;
                                _subCtrl.value = null;
                              },
                              textStyle: itemStyle,
                            ),
                            const SizedBox(height: 4),
                            ...cats.map((c) {
                              final expanded = c.id == catValue;
                              return Theme(
                                data: Theme.of(context).copyWith(dividerColor: Colors.white12),
                                child: ExpansionTile(
                                  key: PageStorageKey('cat_${c.id}'),
                                  initiallyExpanded: expanded,
                                  tilePadding: const EdgeInsets.symmetric(horizontal: 8),
                                  title: _RadioTileDark<int?>(
                                    title: c.nombre,
                                    value: c.id,
                                    groupValue: catValue,
                                    onChanged: (v) {
                                      _catCtrl.value = c.id;
                                      _subCtrl.value = null;
                                    },
                                    textStyle: itemStyle,
                                  ),
                                  childrenPadding: const EdgeInsets.only(left: 8, right: 8, bottom: 6),
                                  children: [
                                    ValueListenableBuilder<int?>(
                                      valueListenable: _subCtrl,
                                      builder: (_, subValue, __) {
                                        return Column(
                                          children: [
                                            _RadioTileDark<int?>(
                                              title: 'Todas las subcategorías',
                                              value: null,
                                              groupValue: subValue,
                                              onChanged: (v) => _subCtrl.value = null,
                                              textStyle: itemStyle?.copyWith(color: Colors.white70),
                                            ),
                                            ...c.subcategorias.map(
                                              (s) => _RadioTileDark<int?>(
                                                title: s.nombre,
                                                value: s.id,
                                                groupValue: subValue,
                                                onChanged: (v) {
                                                  _catCtrl.value = c.id;
                                                  _subCtrl.value = s.id;
                                                },
                                                textStyle: itemStyle,
                                              ),
                                            ),
                                          ],
                                        );
                                      },
                                    ),
                                  ],
                                ),
                              );
                            }),
                          ],
                        );
                      },
                    );
                  },
                ),
              ),

              const Divider(height: 1, color: Colors.white12),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          _catCtrl.value = null;
                          _subCtrl.value = null;
                          widget.onClear();
                        },
                        icon: const Icon(Icons.clear_all, color: Colors.white),
                        label: const Text('Limpiar', style: TextStyle(color: Colors.white)),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Colors.white24),
                          backgroundColor: Colors.white.withOpacity(0.02),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => widget.onApply(_catCtrl.value, _subCtrl.value),
                        icon: const Icon(Icons.check),
                        label: const Text('Aplicar'),
                        style: FilledButton.styleFrom(
                          backgroundColor: cyan,
                          foregroundColor: const Color(0xFF0A0F1D),
                        ),
                      ),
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
}

/* ===== helpers ===== */

class _RadioTileDark<T> extends StatelessWidget {
  final String title;
  final T value;
  final T? groupValue;
  final ValueChanged<T?>? onChanged;
  final TextStyle? textStyle;

  const _RadioTileDark({
    required this.title,
    required this.value,
    required this.groupValue,
    required this.onChanged,
    this.textStyle,
  });

  @override
  Widget build(BuildContext context) {
    return RadioListTile<T>(
      value: value,
      groupValue: groupValue,
      onChanged: onChanged,
      activeColor: const Color(0xFF00C2FF),
      dense: true,
      tileColor: Colors.transparent,
      contentPadding: const EdgeInsets.symmetric(horizontal: 8),
      title: Text(title, style: textStyle),
    );
  }
}

class _DrawerError extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _DrawerError({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.error_outline, color: Colors.orangeAccent),
          const SizedBox(height: 8),
          Text(message, style: const TextStyle(color: Colors.white70)),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: const Text('Reintentar'),
          ),
        ],
      ),
    );
  }
}
