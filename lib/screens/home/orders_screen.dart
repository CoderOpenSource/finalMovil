import 'package:flutter/material.dart';

class OrdersScreen extends StatelessWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Mis pedidos', style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 12),
          const Text('Aquí listaremos tus órdenes pagadas/pendientes.'),
          const SizedBox(height: 24),
          Card(
            child: ListTile(
              title: const Text('Orden #123'),
              subtitle: const Text('PAID — 03/10/2025'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Abrir detalle de orden')),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
