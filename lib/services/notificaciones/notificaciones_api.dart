import '../core/api_client.dart';

class NotificationsApi {
  Future<void> reportPaymentFailed({
    required double total,
    String moneda = 'BS',
    int? carritoId,
    int? metodoPagoId,
    String? stripeCode,
    String? stripeMessage,
    String? paymentIntent,
  }) async {
    final body = {
      'total': total,
      'moneda': moneda,
      if (carritoId != null) 'carrito_id': carritoId,
      if (metodoPagoId != null) 'metodo_pago_id': metodoPagoId,
      if (stripeCode != null) 'stripe_code': stripeCode,
      if (stripeMessage != null) 'stripe_message': stripeMessage,
      if (paymentIntent != null) 'payment_intent': paymentIntent,
    };
    await api.post('/notificaciones/pago-fallido/', body: body);
  }
}

final notificationsApi = NotificationsApi();
