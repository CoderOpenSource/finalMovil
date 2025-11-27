// lib/screens/home/checkout_screen.dart
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_stripe/flutter_stripe.dart' hide PaymentMethod, Card;
import 'package:sistema_creditos_app/models/product.dart';

import '../../services/ventas/cart_api.dart';
import '../../services/ventas/payment_methods_api.dart';
import '../../services/core/api_client.dart'; // ApiException
import 'checkout_success_screen.dart';
import '../../services/notificaciones/notificaciones_api.dart';

// ====== Modo de creación de PaymentIntent ======
// true  -> Crea PI en el cliente (SOLO DESARROLLO). Requiere STRIPE_SECRET_KEY en .env
// false -> El PI lo crea tu backend y te retorna client_secret (Recomendado producción)
const bool kUseLocalCreatePI = true;

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});
  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  bool _loading = true;
  bool _posting = false;

  Cart? _cart;
  List<CartItem> _items = [];
  List<PaymentMethod> _methods = [];
  int? _selectedMethodId;

  String? _lastPaymentIntentId; // id del PaymentIntent (pi_...)
  String? _stripeReference;     // referencia a enviar al backend (pi_...)

  @override
  void initState() {
    super.initState();
    // Publishable key ya se configura en main.dart desde .env
    // Stripe.publishableKey = dotenv.env['STRIPE_PUBLISHABLE_KEY']!;
    // Stripe.instance.applySettings();  // ya lo haces en main.dart
    _bootstrap();
  }

  Future<void> _reportStripeFailure({
    String? code,
    String? message,
  }) async {
    try {
      await notificationsApi.reportPaymentFailed(
        total: _total,
        moneda: 'BS',
        carritoId: _cart?.id,
        metodoPagoId: _selectedMethodId,
        stripeCode: code,
        stripeMessage: message,
        paymentIntent: _lastPaymentIntentId,
      );
    } catch (_) {
      // no bloquees el flujo por fallas de reporte
    }
  }

  Future<void> _bootstrap() async {
    setState(() => _loading = true);
    try {
      final cart = await cartApi.fetchActiveCart();
      final methods = await paymentMethodsApi.list();

      if (kDebugMode) {
        debugPrint('[Checkout] cart: ${cart?.id} items=${cart?.items.length ?? 0}');
        debugPrint('[Checkout] methods: ${methods.length}');
      }

      setState(() {
        _cart = cart;
        _items = cart?.items ?? [];
        _methods = methods;
        if (_methods.isNotEmpty) _selectedMethodId = _methods.first.id;
      });
    } on ApiException catch (e) {
      _toast(e.message);
    } catch (_) {
      _toast('No se pudo cargar datos de checkout');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // ======== Precios (productos con descuento por campaña) ========
  bool _hasDiscount(Product p) =>
      (p.porcentajeDescuento ?? 0) > 0 && p.precioConDescuento != null;

  double _unitPrice(Product p) =>
      _hasDiscount(p) ? p.precioConDescuento! : p.precioUnitario;

  double _lineTotal(CartItem it) => _unitPrice(it.product) * it.cantidad;

  double get _subtotal {
    double sum = 0;
    for (final it in _items) {
      sum += _lineTotal(it);
    }
    return sum;
  }

  double get _couponDiscount => _cart?.descuentoAplicado ?? 0.0;
  double get _total {
    final t = _subtotal - _couponDiscount;
    return t < 0 ? 0 : t;
  }

  String _money(double v) => 'Bs ${v.toStringAsFixed(2)}';

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  /// Crea PaymentIntent (SOLO DESARROLLO). En producción haz esto en tu backend.
  Future<Map<String, dynamic>> _createPaymentIntentOnClient({
    required int amountMinor,
    required String currency,
  }) async {
    final secretKey = dotenv.env['STRIPE_SECRET_KEY'] ?? '';
    if (secretKey.isEmpty || secretKey.startsWith('sk_test_REEMPLAZA')) {
      throw Exception(
        'Falta STRIPE_SECRET_KEY en .env para crear PaymentIntent localmente (solo desarrollo). '
        'En producción, crea el PI en tu backend.',
      );
    }

    final body = {
      'amount': amountMinor.toString(),
      'currency': currency.toLowerCase(),
      'automatic_payment_methods[enabled]': 'true',
    };

    final resp = await StripeApiHandler().post(
      url: 'https://api.stripe.com/v1/payment_intents',
      body: body,
      headers: {
        'Authorization': 'Bearer $secretKey',
        'Content-Type': 'application/x-www-form-urlencoded',
      },
    );

    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw Exception('Stripe PI error: ${resp.statusCode} ${resp.body}');
    }
    return json.decode(resp.body) as Map<String, dynamic>;
  }

  // Extrae "pi_XXXX" desde un client_secret "pi_XXXX_secret_YYYY"
  String? _extractPiIdFromClientSecret(String clientSecret) {
    final idx = clientSecret.indexOf('_secret');
    if (idx > 0) return clientSecret.substring(0, idx);
    return null;
  }

  Future<bool> _payWithStripe() async {
    try {
      // Puedes parametrizar la moneda desde .env si quieres
      final currency = (dotenv.env['STRIPE_CURRENCY'] ?? 'usd').toLowerCase();
      final amountMinor = (_total * 100).round();

      String clientSecret;

      if (kUseLocalCreatePI) {
        // Modo A (solo dev): crear PI en el cliente usando STRIPE_SECRET_KEY del .env
        final pi = await _createPaymentIntentOnClient(
          amountMinor: amountMinor,
          currency: currency,
        );
        clientSecret = pi['client_secret'];
        _lastPaymentIntentId = (pi['id'] as String?);
        _stripeReference = _lastPaymentIntentId; // referencia para backend
      } else {
        // Modo B (recomendado prod): pides al backend que cree el PI y te pase el client_secret
        // Aquí deberías llamar a tu endpoint backend (ej. /api/payments/create-intent/)
        // Ejemplo:
        //
        // final res = await paymentsApi.createIntent(total: _total, currency: currency);
        // clientSecret = res.clientSecret;
        //
        // _lastPaymentIntentId = _extractPiIdFromClientSecret(clientSecret);
        // _stripeReference  = _lastPaymentIntentId;
        //
        throw UnimplementedError(
          'Implementa la creación de PaymentIntent en el backend y obtén client_secret aquí.',
        );
      }

      final appearance = const PaymentSheetAppearance(
        colors: PaymentSheetAppearanceColors(
          primary: Color.fromARGB(255, 21, 1, 63),
          primaryText: Colors.white,
          background: Color(0xFF101826),
          componentBackground: Color(0xFF172034),
          componentText: Colors.white,
          placeholderText: Colors.white,
          icon: Colors.white,
        ),
        shapes: PaymentSheetShape(borderRadius: 12, borderWidth: 1),
      );

      await Stripe.instance.initPaymentSheet(
        paymentSheetParameters: SetupPaymentSheetParameters(
          paymentIntentClientSecret: clientSecret,
          merchantDisplayName: dotenv.env['STRIPE_MERCHANT_NAME'] ?? 'CellAR Demo',
          style: ThemeMode.dark,
          appearance: appearance,
          allowsDelayedPaymentMethods: true,
        ),
      );

      await Stripe.instance.presentPaymentSheet();
      return true;
    } on StripeException catch (e) {
      final code = e.error.code.name;
      final msg  = e.error.localizedMessage ?? e.error.message ?? 'Error en pago';
      await _reportStripeFailure(code: code, message: msg);

      if (e.error.code == FailureCode.Canceled) {
        _toast('Pago cancelado.');
      } else {
        _toast('Stripe: $msg');
      }
      return false;
    } catch (e) {
      await _reportStripeFailure(code: 'unknown', message: e.toString());
      _toast('No se pudo procesar el pago: $e');
      return false;
    }
  }

  Future<void> _createOrderAfterStripe() async {
    setState(() => _posting = true);
    try {
      // Usamos SIEMPRE la referencia de Stripe (PaymentIntent)
      final referencia = (_stripeReference?.trim().isNotEmpty == true) ? _stripeReference!.trim() : null;

      final venta = await cartApi.checkout(
        tipoPagoId: _selectedMethodId ?? 0,
        referencia: referencia, // <-- esto hará que tu backend ponga estado 'pagado'
      );

      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => CheckoutSuccessScreen(venta: venta)),
      );
    } on ApiException catch (e) {
      final data = e.data;
      if (data is Map && data['stock'] is List) {
        _toast((data['stock'] as List).join('\n'));
      } else if (data is Map && data['detalle'] != null) {
        _toast('${data['detalle']}');
      } else {
        _toast(e.message);
      }
    } catch (e) {
      _toast('No se pudo confirmar la compra: $e');
    } finally {
      if (mounted) setState(() => _posting = false);
    }
  }

  Future<void> _onConfirmPressed() async {
    if (_cart == null || _items.isEmpty) {
      _toast('Tu carrito está vacío.');
      return;
    }
    if (_selectedMethodId == null) {
      _toast('Selecciona un método de pago.');
      return;
    }

    // 1) Pagas en Stripe por el total (con cupón descontado si existe)
    final ok = await _payWithStripe();
    if (!ok) return;

    // 2) Creas la venta (el backend revalida cupón y registra el uso)
    await _createOrderAfterStripe();
  }

  @override
  Widget build(BuildContext context) {
    const surface = Color(0xFF0F172A);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Checkout'),
        backgroundColor: const Color(0xFF0A0F1D),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment(0, -1),
            end: Alignment(0, 1),
            colors: [Color(0xFF0B1220), Color(0xFF0A0F1D)],
          ),
        ),
        child: SafeArea(
          child: _loading
              ? const Center(
                  child: SizedBox(height: 28, width: 28, child: CircularProgressIndicator(strokeWidth: 2.8)),
                )
              : _cart == null || _items.isEmpty
                  ? const _EmptyCheckout()
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 140),
                      children: [
                        // ========== Resumen ==========
                        Card(
                          color: surface.withOpacity(0.9),
                          elevation: 0,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Resumen de compra',
                                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16)),
                                const SizedBox(height: 10),
                                ..._items.map((it) {
                                  final p = it.product;
                                  final hasDisc = _hasDiscount(p);
                                  final unit = _unitPrice(p);
                                  final line = _lineTotal(it);

                                  return Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 6),
                                    child: Row(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                children: [
                                                  Expanded(
                                                    child: Text(
                                                      '${p.nombre}  x${it.cantidad}',
                                                      maxLines: 2,
                                                      overflow: TextOverflow.ellipsis,
                                                      style: const TextStyle(
                                                        color: Colors.white,
                                                        fontWeight: FontWeight.w600,
                                                      ),
                                                    ),
                                                  ),
                                                  if (hasDisc)
                                                    Container(
                                                      margin: const EdgeInsets.only(left: 6),
                                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                                      decoration: BoxDecoration(
                                                        color: Colors.green.shade600,
                                                        borderRadius: BorderRadius.circular(8),
                                                      ),
                                                      child: Text(
                                                        '-${(p.porcentajeDescuento!).toStringAsFixed(p.porcentajeDescuento! >= 10 ? 0 : 1)}%',
                                                        style: const TextStyle(
                                                          color: Colors.white,
                                                          fontSize: 11,
                                                          fontWeight: FontWeight.w800,
                                                        ),
                                                      ),
                                                    ),
                                                ],
                                              ),
                                              const SizedBox(height: 2),
                                              Row(
                                                children: [
                                                  Text(
                                                    _money(unit),
                                                    style: const TextStyle(
                                                      color: Colors.white,
                                                      fontWeight: FontWeight.w800,
                                                    ),
                                                  ),
                                                  if (hasDisc) ...[
                                                    const SizedBox(width: 8),
                                                    Text(
                                                      _money(p.precioUnitario),
                                                      style: const TextStyle(
                                                        color: Colors.white54,
                                                        decoration: TextDecoration.lineThrough,
                                                      ),
                                                    ),
                                                  ],
                                                ],
                                              ),
                                            ],
                                          ),
                                        ),
                                        Text(
                                          _money(line),
                                          style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.w700),
                                        ),
                                      ],
                                    ),
                                  );
                                }).toList(),
                                const Divider(color: Colors.white12, height: 18),

                                // Subtotal / Cupón (solo lectura) / Total
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Text('Subtotal', style: TextStyle(color: Colors.white70)),
                                    Text(
                                      _money(_subtotal),
                                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
                                    ),
                                  ],
                                ),

                                if (_couponDiscount > 0) ...[
                                  const SizedBox(height: 6),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Row(
                                        children: [
                                          const Text('Cupón', style: TextStyle(color: Colors.white70)),
                                          const SizedBox(width: 8),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: Colors.purple.shade600,
                                              borderRadius: BorderRadius.circular(8),
                                            ),
                                            child: const Text(
                                              'APLICADO',
                                              style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800),
                                            ),
                                          ),
                                        ],
                                      ),
                                      Text(
                                        '- ${_money(_couponDiscount)}',
                                        style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.w700),
                                      ),
                                    ],
                                  ),
                                ],

                                const SizedBox(height: 6),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Text('Total', style: TextStyle(color: Colors.white70)),
                                    Text(
                                      _money(_total),
                                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),

                        const SizedBox(height: 16),

                        // ========== Métodos de pago ==========
                        Card(
                          color: surface.withOpacity(0.9),
                          elevation: 0,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Padding(
                                  padding: EdgeInsets.fromLTRB(8, 6, 8, 8),
                                  child: Text('Método de pago',
                                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16)),
                                ),
                                ..._methods.map((m) {
                                  return RadioListTile<int>(
                                    value: m.id,
                                    groupValue: _selectedMethodId,
                                    onChanged: (v) => setState(() => _selectedMethodId = v),
                                    activeColor: Colors.white,
                                    tileColor: Colors.transparent,
                                    controlAffinity: ListTileControlAffinity.trailing,
                                    title: Row(
                                      children: [
                                        if (m.imagenUrl != null)
                                          Padding(
                                            padding: const EdgeInsets.only(right: 10),
                                            child: Image.network(m.imagenUrl!, height: 22),
                                          ),
                                        Text(m.nombre, style: const TextStyle(color: Colors.white)),
                                      ],
                                    ),
                                  );
                                }).toList(),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
        ),
      ),

      // ========== Bottom: Total + Pagar ==========
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          decoration: const BoxDecoration(
            color: Color(0xFF0F172A),
            border: Border(top: BorderSide(color: Colors.white12)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Total a pagar', style: TextStyle(color: Colors.white70)),
                  Text(
                    _money(_total),
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 18),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: (_loading || _posting || _cart == null || _items.isEmpty) ? null : _onConfirmPressed,
                  icon: _posting
                      ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.payment_rounded),
                  label: const Text('Pagar con Stripe'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF00FFA3),
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class StripeApiHandler {
  Future<StripeResponse> post({
    required String url,
    required Map<String, String> body,
    required Map<String, String> headers,
  }) async {
    final client = await HttpClient().postUrl(Uri.parse(url));
    headers.forEach((k, v) => client.headers.set(k, v));
    client.write(Uri(queryParameters: body).query);
    final resp = await client.close();
    final text = await resp.transform(const Utf8Decoder()).join();
    return StripeResponse(statusCode: resp.statusCode, body: text);
  }
}

class StripeResponse {
  final int statusCode;
  final String body;
  StripeResponse({required this.statusCode, required this.body});
}

class _EmptyCheckout extends StatelessWidget {
  const _EmptyCheckout();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: const [
            Icon(Icons.remove_shopping_cart_outlined, color: Colors.white54, size: 44),
            SizedBox(height: 8),
            Text('No tienes productos en el carrito',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}
