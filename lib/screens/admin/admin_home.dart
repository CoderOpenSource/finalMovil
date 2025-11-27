// lib/screens/admin/admin_home.dart
import 'package:flutter/material.dart';
import 'package:sistema_creditos_app/services/users/users_api.dart';

// 👇 nuevo import
import 'widgets/admin_drawer.dart';

class AdminHome extends StatefulWidget {
  const AdminHome({super.key});

  @override
  State<AdminHome> createState() => _AdminHomeState();
}

class _AdminHomeState extends State<AdminHome> {
  String _userName = 'Administrador';
  String _role = 'ADMIN';

  @override
  void initState() {
    super.initState();
    _loadCachedUser();
  }

  Future<void> _loadCachedUser() async {
    try {
      final u = await usersApi.getMineFromStorage();
      if (!mounted) return;
      setState(() {
        _userName = (u?.fullName.isNotEmpty == true
                ? u!.fullName
                : (u?.username ?? 'Administrador'));
        _role = (u?.role ?? 'ADMIN').toUpperCase();
      });
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    const bg = Color(0xFF020617); // slate-950
    const cardBg = Color(0xFF0B1120);
    const accent = Color(0xFF8B5CF6); // morado
    const accentSoft = Color(0xFF4F46E5);

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        elevation: 0,
        centerTitle: false,
        backgroundColor: Colors.transparent,
        flexibleSpace: Container(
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
        ),
        title: const Text(
          'Panel de reportes',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        actions: [
          IconButton(
            tooltip: 'Refrescar usuario',
            icon: const Icon(Icons.refresh),
            onPressed: () async {
              try {
                final fresh = await usersApi.me();
                await usersApi.saveUserToStorage(fresh);
                if (!mounted) return;
                setState(() {
                  _userName = fresh.fullName;
                  _role = (fresh.role ?? _role).toUpperCase();
                });
              } catch (e) {
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('No se pudo refrescar: $e')),
                );
              }
            },
          ),
          IconButton(
            tooltip: 'Cerrar sesión',
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await usersApi.logout();
              if (!mounted) return;
              Navigator.of(context)
                  .pushNamedAndRemoveUntil('/login', (r) => false);
            },
          ),
        ],
      ),

      // 👇 Drawer reutilizable, marcado en HOME
      drawer: AdminDrawer(
        userName: _userName,
        role: _role,
        current: AdminPage.home,
      ),

      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Reportes de ventas',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Consulta el desempeño de tu tienda: ventas, productos, usuarios e inventario.',
                style: TextStyle(color: Colors.white60),
              ),
              const SizedBox(height: 18),

              LayoutBuilder(
                builder: (ctx, constraints) {
                  final isWide = constraints.maxWidth >= 640;
                  final crossAxisCount = isWide ? 2 : 1;

                  return GridView.count(
                    crossAxisCount: crossAxisCount,
                    childAspectRatio: isWide ? 1.9 : 1.7,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisSpacing: 14,
                    mainAxisSpacing: 14,
                    children: [
                      _ReportCard(
                        bg: cardBg,
                        gradient: const LinearGradient(
                          begin: Alignment(-1, -1),
                          end: Alignment(1, 1),
                          colors: [
                            Color(0xFF1F2937),
                            Color(0xFF4C1D95),
                          ],
                        ),
                        icon: Icons.bar_chart_rounded,
                        iconColor: accent,
                        title: 'Ventas por fecha',
                        description:
                            'Filtra ventas por rango de fechas, métodos de pago y estado.',
                        chip: 'Ver reporte',
                        onTap: () => Navigator.of(context).pushNamed(
                            '/admin/reportes/ventas-fecha'),
                      ),
                      _ReportCard(
                        bg: cardBg,
                        gradient: const LinearGradient(
                          begin: Alignment(-1, -1),
                          end: Alignment(1, 1),
                          colors: [
                            Color(0xFF1F2937),
                            Color(0xFF7C2D12),
                          ],
                        ),
                        icon: Icons.emoji_events_outlined,
                        iconColor: const Color(0xFFFACC15),
                        title: 'Productos más vendidos',
                        description:
                            'Top productos por unidades, importe y margen.',
                        chip: 'Ranking',
                        onTap: () => Navigator.of(context).pushNamed(
                            '/admin/reportes/top-productos'),
                      ),
                      _ReportCard(
                        bg: cardBg,
                        gradient: const LinearGradient(
                          begin: Alignment(-1, -1),
                          end: Alignment(1, 1),
                          colors: [
                            Color(0xFF1F2937),
                            Color(0xFF0369A1),
                          ],
                        ),
                        icon: Icons.group_outlined,
                        iconColor: const Color(0xFF38BDF8),
                        title: 'Usuarios activos',
                        description:
                            'Clientes con más compras, tickets promedio y recurrencia.',
                        chip: 'Analizar',
                        onTap: () => Navigator.of(context).pushNamed(
                            '/admin/reportes/usuarios-activos'),
                      ),
                      _ReportCard(
                        bg: cardBg,
                        gradient: const LinearGradient(
                          begin: Alignment(-1, -1),
                          end: Alignment(1, 1),
                          colors: [
                            Color(0xFF1F2937),
                            accentSoft,
                          ],
                        ),
                        icon: Icons.inventory_2_outlined,
                        iconColor: const Color(0xFF22C55E),
                        title: 'Inventario actual',
                        description:
                            'Stock disponible, productos críticos y valoración de inventario.',
                        chip: 'Detalle',
                        onTap: () => Navigator.of(context).pushNamed(
                            '/admin/reportes/inventario-actual'),
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// _ReportCard se queda igual que lo tenías
class _ReportCard extends StatelessWidget {
  final Color bg;
  final LinearGradient gradient;
  final IconData icon;
  final Color iconColor;
  final String title;
  final String description;
  final String chip;
  final VoidCallback onTap;

  const _ReportCard({
    required this.bg,
    required this.gradient,
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.description,
    required this.chip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(18),
          gradient: gradient,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.35),
              blurRadius: 18,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.18),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: iconColor, size: 26),
            ),
            const SizedBox(height: 14),
            Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              description,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 13,
              ),
            ),
            const Spacer(),
            Align(
              alignment: Alignment.bottomLeft,
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: Colors.white24),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.visibility_outlined,
                        size: 14, color: Colors.white70),
                    const SizedBox(width: 6),
                    Text(
                      chip,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}