// lib/screens/products/review_modal.dart
import 'package:flutter/material.dart';
import '../../models/product.dart'; // aquí está ProductReview

/// Resultado del formulario de reseña
class ReviewFormResult {
  final int rating;
  final String titulo;
  final String comentario;

  ReviewFormResult({
    required this.rating,
    required this.titulo,
    required this.comentario,
  });
}

/// Muestra el modal de reseña y devuelve los datos llenados.
/// Si el usuario cancela, devuelve null.
Future<ReviewFormResult?> showReviewFormDialog(
  BuildContext context, {
  ProductReview? initial,
}) async {
  return showDialog<ReviewFormResult?>(
    context: context,
    builder: (_) => _ReviewFormDialog(initial: initial),
  );
}

class _ReviewFormDialog extends StatefulWidget {
  final ProductReview? initial;

  const _ReviewFormDialog({this.initial});

  @override
  State<_ReviewFormDialog> createState() => _ReviewFormDialogState();
}

class _ReviewFormDialogState extends State<_ReviewFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late int _rating;
  late TextEditingController _titleCtrl;
  late TextEditingController _commentCtrl;

  @override
  void initState() {
    super.initState();
    _rating = widget.initial?.rating ?? 5;
    _titleCtrl = TextEditingController(text: widget.initial?.titulo ?? '');
    _commentCtrl = TextEditingController(text: widget.initial?.comentario ?? '');
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _commentCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    final result = ReviewFormResult(
      rating: _rating,
      titulo: _titleCtrl.text.trim(),
      comentario: _commentCtrl.text.trim(),
    );
    Navigator.of(context).pop(result);
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.initial != null;

    return AlertDialog(
      backgroundColor: const Color(0xFF0F172A),
      title: Text(
        isEditing ? 'Editar reseña' : 'Escribir reseña',
        style: const TextStyle(color: Colors.white),
      ),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Selector de estrellas
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(5, (i) {
                  final idx = i + 1;
                  final filled = idx <= _rating;
                  return IconButton(
                    onPressed: () {
                      setState(() => _rating = idx);
                    },
                    icon: Icon(
                      filled ? Icons.star : Icons.star_border,
                      color: Colors.amber,
                    ),
                  );
                }),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _titleCtrl,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  labelText: 'Título (opcional)',
                  labelStyle: TextStyle(color: Colors.white70),
                ),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _commentCtrl,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  labelText: 'Comentario',
                  labelStyle: TextStyle(color: Colors.white70),
                ),
                maxLines: 3,
                validator: (v) {
                  if (v == null || v.trim().isEmpty) {
                    return 'Escribe al menos un comentario breve';
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, null),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text(isEditing ? 'Actualizar' : 'Publicar'),
        ),
      ],
    );
  }
}
