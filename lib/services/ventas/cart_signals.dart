// lib/services/ventas/cart_signals.dart
import 'package:flutter/foundation.dart';
import 'cart_api.dart';

class CartSignals {
  static final count = ValueNotifier<int>(0);

  static Future<void> reload() async {
    try {
      final c = await cartApi.fetchCounters();
      count.value = c.totalCantidad;
    } catch (e) {
      if (kDebugMode) debugPrint('[CartSignals] reload error: $e');
    }
  }
}
