import 'package:flutter/material.dart';
import '../../models/offer.dart';

class OffersSection extends StatelessWidget {
  final String title;
  final List<Offer> offers;
  final void Function(Offer) onTap;

  const OffersSection({
    super.key,
    required this.title,
    required this.offers,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    if (offers.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(title, style: Theme.of(context).textTheme.titleLarge),
            const Spacer(),
            TextButton(onPressed: () {}, child: const Text('Ver todos')),
          ],
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 160,
          child: ListView.separated(
            padding: const EdgeInsets.only(right: 8),
            scrollDirection: Axis.horizontal,
            itemCount: offers.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (context, i) => _OfferCard(offer: offers[i], onTap: onTap),
          ),
        ),
      ],
    );
  }
}

class _OfferCard extends StatelessWidget {
  final Offer offer;
  final void Function(Offer) onTap;
  const _OfferCard({required this.offer, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final discount = offer.discountPct;
    final chip = discount >= 1
        ? Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.green.shade600,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text('-${discount.toStringAsFixed(discount >= 10 ? 0 : 1)}%',
                style: const TextStyle(fontWeight: FontWeight.w700)),
          )
        : const SizedBox.shrink();

    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => onTap(offer),
      child: Ink(
        width: 220,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white10),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top row: nombre + chip descuento
              Row(
                children: [
                  Expanded(
                    child: Text(
                      offer.name,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  chip,
                ],
              ),
              const SizedBox(height: 6),
              Text('${offer.credits} créditos',
                  style: Theme.of(context).textTheme.bodySmall),
              const Spacer(),
              Row(
                children: [
                  Text(
                    formatMoney(offer.currency, offer.priceFinal),
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(width: 8),
                  if (offer.priceOriginal > offer.priceFinal)
                    Text(
                      formatMoney(offer.currency, offer.priceOriginal),
                      style: const TextStyle(
                        color: Colors.white54,
                        decoration: TextDecoration.lineThrough,
                      ),
                    ),
                  const Spacer(),
                  const Icon(Icons.chevron_right),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
