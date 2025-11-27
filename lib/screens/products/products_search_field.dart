import 'dart:async';
import 'package:flutter/material.dart';

class ProductsSearchField extends StatefulWidget {
  final String? initialText;
  final String hintText;
  final ValueChanged<String> onChanged;
  final ValueChanged<String>? onSubmit;

  const ProductsSearchField({
    super.key,
    required this.hintText,
    required this.onChanged,
    this.onSubmit,
    this.initialText,
  });

  @override
  State<ProductsSearchField> createState() => _ProductsSearchFieldState();
}

class _ProductsSearchFieldState extends State<ProductsSearchField> {
  late final TextEditingController _ctrl;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.initialText ?? '');
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _ctrl.dispose();
    super.dispose();
  }

  void _onTextChanged(String v) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      widget.onChanged(v);
    });
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: kToolbarHeight * .72,
      child: TextField(
        controller: _ctrl,
        onChanged: _onTextChanged,
        onSubmitted: widget.onSubmit,
        style: const TextStyle(color: Colors.white),
        cursorColor: Colors.white70,
        decoration: InputDecoration(
          hintText: widget.hintText,
          hintStyle: const TextStyle(color: Colors.white54),
          prefixIcon: const Icon(Icons.search, color: Colors.white70),
          filled: true,
          fillColor: Colors.white.withOpacity(0.06),
          contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 12),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.white.withOpacity(0.12)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFF00C2FF), width: 1.6),
          ),
        ),
      ),
    );
  }
}
