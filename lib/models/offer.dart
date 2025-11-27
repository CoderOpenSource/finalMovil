class Offer {
  final int id;
  final String name;
  final int credits;
  final String currency; // 'BOB' | 'USD'
  final double priceOriginal;
  final double priceFinal; // con descuento

  const Offer({
    required this.id,
    required this.name,
    required this.credits,
    required this.currency,
    required this.priceOriginal,
    required this.priceFinal,
  });

  double get discountPct {
    if (priceOriginal <= 0) return 0;
    final pct = (1 - (priceFinal / priceOriginal)) * 100;
    return pct < 0 ? 0 : pct;
  }
}

String formatMoney(String currency, double amount) {
  final symbol = currency == 'USD' ? r'$' : 'Bs ';
  return '$symbol${amount.toStringAsFixed(2)}';
}
