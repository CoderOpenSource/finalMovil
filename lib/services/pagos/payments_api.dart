import '../core/api_client.dart';

class OrderItemDto {
  final int packageId;
  final String name;
  final int credits;
  final double unitPrice;
  final int quantity;
  final double lineSubtotal;
  final double lineTotal;

  OrderItemDto({
    required this.packageId,
    required this.name,
    required this.credits,
    required this.unitPrice,
    required this.quantity,
    required this.lineSubtotal,
    required this.lineTotal,
  });

  factory OrderItemDto.fromMap(Map<String, dynamic> m) {
    final pkg = m['package'] as Map?;
    return OrderItemDto(
      packageId: (pkg?['id'] as num?)?.toInt() ?? 0,
      name: (m['name'] ?? '') as String,
      credits: (m['credits'] as num).toInt(),
      unitPrice: double.parse((m['unit_price'] ?? '0').toString()),
      quantity: (m['quantity'] as num).toInt(),
      lineSubtotal: double.parse((m['line_subtotal'] ?? '0').toString()),
      lineTotal: double.parse((m['line_total'] ?? '0').toString()),
    );
  }
}

class PaymentDto {
  final int id;
  final String status; // INIT / REQUIRES_ACTION / CAPTURED / ...
  final String methodCode;
  final String provider;
  final String providerPaymentId;
  final String providerClientSecret; // si Stripe
  final double amount;
  final String currency;

  PaymentDto({
    required this.id,
    required this.status,
    required this.methodCode,
    required this.provider,
    required this.providerPaymentId,
    required this.providerClientSecret,
    required this.amount,
    required this.currency,
  });

  factory PaymentDto.fromMap(Map<String, dynamic> m) {
    final method = m['method'] as Map?;
    return PaymentDto(
      id: (m['id'] as num).toInt(),
      status: (m['status'] ?? 'INIT') as String,
      methodCode: (method?['code'] ?? '') as String,
      provider: (m['provider'] ?? '') as String,
      providerPaymentId: (m['provider_payment_id'] ?? '') as String,
      providerClientSecret: (m['provider_client_secret'] ?? '') as String,
      amount: double.parse((m['amount'] ?? '0').toString()),
      currency: (m['currency'] ?? 'BOB') as String,
    );
  }
}

class ReceiptDto {
  final String number;
  final String series;
  final String pdfUrl;
  final double totalAmount;
  final String currency;

  ReceiptDto({
    required this.number,
    required this.series,
    required this.pdfUrl,
    required this.totalAmount,
    required this.currency,
  });

  factory ReceiptDto.fromMap(Map<String, dynamic> m) {
    return ReceiptDto(
      number: (m['number'] ?? '') as String,
      series: (m['series'] ?? '') as String,
      pdfUrl: (m['pdf_url'] ?? '') as String,
      totalAmount: double.parse((m['total_amount'] ?? '0').toString()),
      currency: (m['currency'] ?? 'BOB') as String,
    );
  }
}

class OrderDto {
  final int id;
  final String state; // DRAFT / PENDING / PAID / CANCELED
  final String currency;
  final double subtotal;
  final double totalAmount;
  final String buyerName;
  final String buyerEmail;
  final List<OrderItemDto> items;
  final PaymentDto? payment;
  final ReceiptDto? receipt;

  OrderDto({
    required this.id,
    required this.state,
    required this.currency,
    required this.subtotal,
    required this.totalAmount,
    required this.buyerName,
    required this.buyerEmail,
    required this.items,
    this.payment,
    this.receipt,
  });

  factory OrderDto.fromMap(Map<String, dynamic> m) {
    final itemsList = (m['items'] as List? ?? const [])
        .map((e) => OrderItemDto.fromMap((e as Map).cast<String, dynamic>()))
        .toList();

    PaymentDto? payment;
    if (m['payment'] != null) {
      payment = PaymentDto.fromMap((m['payment'] as Map).cast<String, dynamic>());
    }

    ReceiptDto? receipt;
    if (m['receipt'] != null) {
      receipt = ReceiptDto.fromMap((m['receipt'] as Map).cast<String, dynamic>());
    }

    return OrderDto(
      id: (m['id'] as num).toInt(),
      state: (m['state'] ?? 'DRAFT') as String,
      currency: (m['currency'] ?? 'BOB') as String,
      subtotal: double.parse((m['subtotal'] ?? '0').toString()),
      totalAmount: double.parse((m['total_amount'] ?? '0').toString()),
      buyerName: (m['buyer_name'] ?? '') as String,
      buyerEmail: (m['buyer_email'] ?? '') as String,
      items: itemsList,
      payment: payment,
      receipt: receipt,
    );
  }
}

class PaymentsApi {
  /// Crea una orden desde un paquete visible.
  /// request: { package_id, payment_method, quantity }
  Future<OrderDto> createOrderFromPackage({
    required int packageId,
    required String paymentMethodCode, // ej: 'stripe' | 'qr' | 'transferencia'
    int quantity = 1,
  }) async {
    final body = {
      'package_id': packageId,
      'payment_method': paymentMethodCode,
      'quantity': quantity,
    };
    final data = await api.post('/pagos/orders/create-from-package', body: body) as Map;
    return OrderDto.fromMap(data.cast<String, dynamic>());
  }

  /// Lista mis órdenes (paginado o lista directa).
  Future<List<OrderDto>> listMyOrders() async {
    final data = await api.get('/pagos/orders/mine');
    final List raw = (data is Map && data['results'] is List) ? data['results'] as List
                 : (data is List) ? data
                 : const [];
    return raw.map((e) => OrderDto.fromMap((e as Map).cast<String, dynamic>())).toList();
  }

  /// Mock de captura: marca CAPTURED en backend, emite Receipt y abona créditos.
  /// Si usas Stripe real, solo llama esto después de confirmar el pago.
  Future<OrderDto> capturePayment({required int paymentId, String? pdfUrl}) async {
    final data = await api.post('/pagos/payments/$paymentId/capture', body: {
      if (pdfUrl != null && pdfUrl.isNotEmpty) 'pdf_url': pdfUrl,
    }) as Map;
    return OrderDto.fromMap(data.cast<String, dynamic>());
  }
}

final paymentsApi = PaymentsApi();
