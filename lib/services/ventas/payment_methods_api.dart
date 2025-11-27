// lib/services/ventas/payment_methods_api.dart
import '../core/api_client.dart';

int _asInt(dynamic v) {
  if (v == null) return 0;
  if (v is int) return v;
  if (v is num) return v.toInt();
  if (v is String) return int.tryParse(v) ?? 0;
  return int.tryParse(v.toString()) ?? 0;
}

class PaymentMethod {
  final int id;
  final String nombre;
  final String? imagenUrl;

  PaymentMethod({required this.id, required this.nombre, this.imagenUrl});

  factory PaymentMethod.fromJson(Map<String, dynamic> j) {
    return PaymentMethod(
      id: _asInt(j['id']),
      nombre: (j['nombre'] ?? '') as String,
      imagenUrl: j['imagen_url'] as String?,
    );
  }
}

class PaymentMethodsApi {
  final ApiClient _api;
  PaymentMethodsApi(this._api);

  /// GET /tipos-pago/
  Future<List<PaymentMethod>> list() async {
    final data = await _api.get('/tipos-pago/') as List<dynamic>;
    return data.map((e) => PaymentMethod.fromJson(e as Map<String, dynamic>)).toList();
  }
}

final paymentMethodsApi = PaymentMethodsApi(api);
