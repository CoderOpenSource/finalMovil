// lib/services/ventas/cart_api.dart
import 'dart:async';
import 'package:flutter/foundation.dart';
import '../core/api_client.dart';
import '../../models/product.dart';

double _asDouble(dynamic v) {
  if (v == null) return 0.0;
  if (v is num) return v.toDouble();
  if (v is String) return double.tryParse(v) ?? 0.0;
  return double.tryParse(v.toString()) ?? 0.0;
}

int _asInt(dynamic v) {
  if (v == null) return 0;
  if (v is int) return v;
  if (v is num) return v.toInt();
  if (v is String) return int.tryParse(v) ?? 0;
  return int.tryParse(v.toString()) ?? 0;
}

String _asString(dynamic v) => v?.toString() ?? '';

class CartItem {
  final int id;
  final Product product;
  final int cantidad;

  CartItem({required this.id, required this.product, required this.cantidad});

  factory CartItem.fromJson(Map<String, dynamic> j) {
    return CartItem(
      id: _asInt(j['id']),
      product: Product.fromJson(j['producto'] as Map<String, dynamic>),
      cantidad: _asInt(j['cantidad']),
    );
  }
}

class Cart {
  final int id;
  final int usuario; // id del user
  final String username;
  final String? usuarioNombre;
  final String estado; // activo | confirmado | abandonado
  final String fechaActualizacion; // ISO
  final double totalEstimado;      // subtotal del carrito
  final int? cuponId;              // id del cupón aplicado (o null)
  final double descuentoAplicado;  // descuento tentativo guardado en carrito
  final List<CartItem> items;

  Cart({
    required this.id,
    required this.usuario,
    required this.username,
    required this.usuarioNombre,
    required this.estado,
    required this.fechaActualizacion,
    required this.totalEstimado,
    required this.cuponId,
    required this.descuentoAplicado,
    required this.items,
  });

  double get totalConDescuento {
    final t = totalEstimado - descuentoAplicado;
    return t < 0 ? 0 : t;
  }

  /// ✅ Considera cupón asignado aunque el descuento sea 0 (ej.: shipping).
  bool get hasCoupon => (cuponId != null);

  factory Cart.fromJson(Map<String, dynamic> j) {
    final itemsJson = (j['items'] as List?) ?? const [];
    return Cart(
      id: _asInt(j['id']),
      usuario: _asInt(j['usuario']),
      username: (j['username'] as String?) ?? '',
      usuarioNombre: j['usuario_nombre'] as String?,
      estado: _asString(j['estado']),
      fechaActualizacion: _asString(j['fecha_actualizacion']),
      totalEstimado: _asDouble(j['total_estimado']),
      cuponId: j['cupon'] == null ? null : _asInt(j['cupon']),
      descuentoAplicado: _asDouble(j['descuento_aplicado']),
      items: itemsJson.map((e) => CartItem.fromJson(e as Map<String, dynamic>)).toList(),
    );
  }
}

class CartCounters {
  final int totalItems;    // productos distintos
  final int totalCantidad; // suma de cantidades
  CartCounters(this.totalItems, this.totalCantidad);

  factory CartCounters.fromJson(Map<String, dynamic> j) =>
      CartCounters(_asInt(j['total_items']), _asInt(j['total_cantidad']));
}

/// Respuesta de /carritos/aplicar-cupon/
class ApplyCouponResult {
  final String codigo;
  final String tipo;        // percent | fixed | shipping
  final double valor;       // puede venir 0 si null
  final double subtotal;    // backend manda string -> parseado a double
  final double descuento;   // idem
  final double total;       // idem
  final bool requiereCanje; // <- importante para el flujo

  ApplyCouponResult({
    required this.codigo,
    required this.tipo,
    required this.valor,
    required this.subtotal,
    required this.descuento,
    required this.total,
    required this.requiereCanje,
  });

  factory ApplyCouponResult.fromJson(Map<String, dynamic> j) {
    double _d(v) {
      if (v == null) return 0.0;
      if (v is num) return v.toDouble();
      if (v is String) return double.tryParse(v) ?? 0.0;
      return double.tryParse(v.toString()) ?? 0.0;
    }
    return ApplyCouponResult(
      codigo: (j['codigo'] ?? '') as String,
      tipo: (j['tipo'] ?? '') as String,
      valor: _d(j['valor']),
      subtotal: _d(j['subtotal']),
      descuento: _d(j['descuento']),
      total: _d(j['total']),
      // acepta cualquiera de los dos nombres
      requiereCanje: (j['requiere_canje'] == true) || (j['requires_redemption'] == true),
    );
  }
}

class VentaResult {
  final int id;
  final String fechaVenta;
  final double total;
  final String estado; // pendiente | pagado | fallido
  final Map<String, dynamic>? tipoPago; // {id, nombre, imagen_url?}
  final Map<String, dynamic>? factura;  // {numero_factura, archivo_pdf_url, ...}
  final List<Map<String, dynamic>> detalles;

  VentaResult({
    required this.id,
    required this.fechaVenta,
    required this.total,
    required this.estado,
    this.tipoPago,
    this.factura,
    required this.detalles,
  });

  factory VentaResult.fromJson(Map<String, dynamic> j) {
    return VentaResult(
      id: _asInt(j['id']),
      fechaVenta: _asString(j['fecha_venta']),
      total: _asDouble(j['total']),
      estado: _asString(j['estado']),
      tipoPago: j['tipo_pago'] as Map<String, dynamic>?,
      factura: j['factura'] as Map<String, dynamic>?,
      detalles: (j['detalles'] as List?)?.cast<Map<String, dynamic>>() ?? const [],
    );
  }
}

class CartApi {
  final ApiClient _api;
  CartApi(this._api);

  // ========== Carritos ==========
  Future<Cart?> fetchActiveCart() async {
    try {
      final basic = await _api.get('/carritos/activo/');
      if (kDebugMode) debugPrint('[CartApi] /carritos/activo -> $basic');

      final itemsJson = await _api.get('/items-carrito/') as List<dynamic>;
      final merged = {
        ...basic as Map<String, dynamic>,
        'items': itemsJson,
      };
      return Cart.fromJson(merged);
    } on ApiException catch (e) {
      if (e.status == 404) return null;
      rethrow;
    }
  }

  Future<List<Cart>> fetchMyCarts() async {
    final data = await _api.get('/carritos/') as List<dynamic>;
    return data.map((m0) {
      final m = m0 as Map<String, dynamic>;
      return Cart(
        id: _asInt(m['id']),
        usuario: _asInt(m['usuario']),
        username: '',
        usuarioNombre: m['usuario_nombre'] as String?,
        estado: _asString(m['estado']),
        fechaActualizacion: _asString(m['fecha_actualizacion']),
        totalEstimado: _asDouble(m['total_estimado']),
        cuponId: m['cupon'] == null ? null : _asInt(m['cupon']),
        descuentoAplicado: _asDouble(m['descuento_aplicado']),
        items: const [],
      );
    }).toList();
  }

  Future<CartCounters> fetchCounters() async {
    final data = await _api.get('/carritos/total-items/');
    return CartCounters.fromJson(data as Map<String, dynamic>);
  }

  Future<Cart> createEmptyCart({required int usuarioId}) async {
    final data = await _api.post('/carritos/', body: {'usuario': usuarioId});
    return Cart(
      id: _asInt(data['id']),
      usuario: _asInt(data['usuario']),
      username: '',
      usuarioNombre: data['usuario_nombre'] as String?,
      estado: _asString(data['estado']),
      fechaActualizacion: _asString(data['fecha_actualizacion']),
      totalEstimado: _asDouble(data['total_estimado']),
      cuponId: data['cupon'] == null ? null : _asInt(data['cupon']),
      descuentoAplicado: _asDouble(data['descuento_aplicado']),
      items: const [],
    );
  }

  // ========== Ítems del carrito ==========
  Future<List<CartItem>> fetchActiveItems() async {
    final list = await _api.get('/items-carrito/');
    return (list as List)
        .map((e) => CartItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<CartItem> addToCart({required int productId, int cantidad = 1}) async {
    final data = await _api.post('/items-carrito/', body: {
      'producto_id': productId,
      'cantidad': cantidad,
    });
    return CartItem.fromJson(data as Map<String, dynamic>);
  }

  Future<CartItem> updateItemQuantity({required int itemId, required int cantidad}) async {
    final data = await _api.patch('/items-carrito/$itemId/', body: {'cantidad': cantidad});
    return CartItem.fromJson(data as Map<String, dynamic>);
  }

  Future<void> removeItem({required int itemId}) async {
    await _api.delete('/items-carrito/$itemId/');
  }

  Future<void> clearActiveCart() async {
    final items = await fetchActiveItems();
    for (final it in items) {
      await removeItem(itemId: it.id);
    }
  }

  // ========== Cupones sobre el carrito ==========
  /// Intenta aplicar el cupón al carrito activo en backend (no consume uso).
  /// Si backend responde 400 con “Debes canjear…”, primero llama a `cuponesApi.redeemCoupon(...)` y reintenta.
  Future<ApplyCouponResult> applyCoupon(String code) async {
    final data = await _api.post('/carritos/aplicar-cupon/', body: {'codigo': code});
    return ApplyCouponResult.fromJson((data as Map).cast<String, dynamic>());
  }

  /// Remueve el cupón del carrito activo en backend.
  Future<Map<String, dynamic>> removeCoupon() async {
    final data = await _api.delete('/carritos/remover-cupon/');
    return (data as Map).cast<String, dynamic>();
  }

 Future<VentaResult> checkout({required int tipoPagoId, String? referencia}) async {
  final body = {
    'tipo_pago_id': tipoPagoId,
    if (referencia != null && referencia.isNotEmpty) 'referencia_pago': referencia,
  };

  if (kDebugMode) {
    debugPrint('[CartApi.checkout] POST /ventas/ body=$body');
  }

  try {
    final data = await _api.post('/ventas/', body: body);

    if (kDebugMode) {
      debugPrint('[CartApi.checkout] response=$data');
    }

    return VentaResult.fromJson((data as Map).cast<String, dynamic>());
  } on ApiException catch (e) {
    if (kDebugMode) {
      debugPrint('[CartApi.checkout] ❌ status=${e.status} body=${e.data}');
    }
    rethrow;
  }
}


  // ========== (Admin) ==========
  Future<List<Cart>> fetchAllCartsAdmin() async {
    final all = await _api.get('/carritos/todos/');
    return (all as List).map((e) => Cart.fromJson(e as Map<String, dynamic>)).toList();
  }
}

final cartApi = CartApi(api);
