// lib/screens/admin/widgets/admin_drawer.dart
import 'package:flutter/material.dart';
import '../../../services/users/users_api.dart'; // 👈 importa el api de usuario

/// Secciones del panel admin
enum AdminPage {
  home,
  ventasFecha,
  topProductos,
  usuariosActivos,
  inventarioActual,
}

class AdminDrawer extends StatelessWidget {
  final String userName;
  final String role;
  final AdminPage current;

  const AdminDrawer({
    super.key,
    required this.userName,
    required this.role,
    required this.current,
  });

  @override
  Widget build(BuildContext context) {
    return Drawer(
      backgroundColor: const Color(0xFF020617),
      child: ListView(
        children: [
          UserAccountsDrawerHeader(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment(-1, 0),
                end: Alignment(1, 0),
                colors: [
                  Color(0xFF111827),
                  Color(0xFF4C1D95),
                ],
              ),
            ),
            accountName: Text(userName),
            accountEmail: Text('Rol: ${role.toUpperCase()}'),
            currentAccountPicture: const CircleAvatar(
              backgroundColor: Colors.white10,
              child: Icon(Icons.admin_panel_settings, size: 28),
            ),
          ),

          // HOME
          _DrawerTile(
            title: 'Panel de reportes',
            icon: Icons.dashboard_outlined,
            highlighted: current == AdminPage.home,
            onTap: () {
              if (current == AdminPage.home) {
                Navigator.pop(context); // solo cerrar drawer
              } else {
                Navigator.of(context)
                    .pushReplacementNamed('/admin'); // ruta home admin
              }
            },
          ),

          const Padding(
            padding: EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Text(
              'MÓDULO REPORTES',
              style: TextStyle(
                color: Colors.white70,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
              ),
            ),
          ),

          _DrawerTile(
            title: 'Ventas por fecha',
            icon: Icons.description_outlined,
            highlighted: current == AdminPage.ventasFecha,
            onTap: () {
              if (current == AdminPage.ventasFecha) {
                Navigator.pop(context);
              } else {
                Navigator.of(context).pushReplacementNamed(
                    '/admin/reportes/ventas-fecha');
              }
            },
          ),
          _DrawerTile(
            title: 'Productos más vendidos',
            icon: Icons.emoji_events_outlined,
            highlighted: current == AdminPage.topProductos,
            onTap: () {
              if (current == AdminPage.topProductos) {
                Navigator.pop(context);
              } else {
                Navigator.of(context).pushReplacementNamed(
                    '/admin/reportes/top-productos');
              }
            },
          ),
          _DrawerTile(
            title: 'Usuarios activos',
            icon: Icons.group_outlined,
            highlighted: current == AdminPage.usuariosActivos,
            onTap: () {
              if (current == AdminPage.usuariosActivos) {
                Navigator.pop(context);
              } else {
                Navigator.of(context).pushReplacementNamed(
                    '/admin/reportes/usuarios-activos');
              }
            },
          ),
          _DrawerTile(
            title: 'Inventario actual',
            icon: Icons.inventory_2_outlined,
            highlighted: current == AdminPage.inventarioActual,
            onTap: () {
              if (current == AdminPage.inventarioActual) {
                Navigator.pop(context);
              } else {
                Navigator.of(context).pushReplacementNamed(
                    '/admin/reportes/inventario-actual');
              }
            },
          ),

          const Divider(color: Colors.white12, height: 24),

          const Padding(
            padding: EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: Text(
              'CUENTA',
              style: TextStyle(
                color: Colors.white70,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
              ),
            ),
          ),

          // 🔴 Cerrar sesión
          _DrawerTile(
            title: 'Cerrar sesión',
            icon: Icons.logout,
            highlighted: false,
            onTap: () async {
              final confirmed = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: const Text('Cerrar sesión'),
                      content: const Text(
                          '¿Seguro que quieres cerrar la sesión actual?'),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.of(ctx).pop(false),
                          child: const Text('Cancelar'),
                        ),
                        FilledButton(
                          onPressed: () => Navigator.of(ctx).pop(true),
                          child: const Text('Salir'),
                        ),
                      ],
                    ),
                  ) ??
                  false;

              if (!confirmed) return;

              await usersApi.logout();
              if (!context.mounted) return;

              Navigator.of(context)
                  .pushNamedAndRemoveUntil('/login', (r) => false);
            },
          ),
        ],
      ),
    );
  }
}

class _DrawerTile extends StatelessWidget {
  final String title;
  final IconData icon;
  final bool highlighted;
  final VoidCallback onTap;

  const _DrawerTile({
    required this.title,
    required this.icon,
    required this.highlighted,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tile = ListTile(
      leading: Icon(
        icon,
        color: highlighted ? Colors.black : Colors.white70,
      ),
      title: Text(
        title,
        style: TextStyle(
          color: highlighted ? Colors.black : Colors.white,
          fontWeight: highlighted ? FontWeight.w700 : FontWeight.w500,
        ),
      ),
      onTap: onTap,
    );

    if (!highlighted) return tile;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFF8B5CF6),
        borderRadius: BorderRadius.circular(12),
      ),
      child: tile,
    );
  }
}
