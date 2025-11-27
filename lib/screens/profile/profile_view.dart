// lib/screens/profile/profile_view.dart
import 'package:flutter/material.dart';
import 'package:sistema_creditos_app/screens/profile/my_cuopons_view.dart';
import 'package:sistema_creditos_app/screens/profile/my_purchases_view.dart';
import 'package:sistema_creditos_app/screens/profile/my_notifications_view.dart';
import 'package:sistema_creditos_app/screens/profile/my_reviews_view.dart';
import '../../services/users/users_api.dart';

class ProfileView extends StatefulWidget {
  const ProfileView({super.key});

  @override
  State<ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<ProfileView> {
  UserProfile? _profile;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  Future<void> _fetch() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final p = await usersApi.me(); // /auth/me recomendado
      if (!mounted) return;
      setState(() {
        _profile = p;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
      });
    } finally {
      if (!mounted) return;
      setState(() {
        _loading = false;
      });
    }
  }

  Future<void> _logout() async {
    await usersApi.logout();
    if (!mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil('/login', (r) => false);
  }

  void _goToMyCoupons() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const MyCouponsView(),
      ),
    );
  }

  void _goToMyPurchases() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const MyPurchasesView(),
      ),
    );
  }

  void _goToMyNotifications() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const MyNotificationsView(),
      ),
    );
  }
    void _goToMyReviews() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const MyReviewsView(),
      ),
    );
  }


  @override
  Widget build(BuildContext context) {
    const colors = _CellARColors();

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF0A0F1D),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        titleSpacing: 0,
        title: const Text('Mi perfil'),
        leading: IconButton(
          tooltip: 'Ajustes',
          icon: const Icon(Icons.settings_outlined),
          onPressed: () {
            // TODO: abrir ajustes si aplica
          },
        ),
        actions: [
          IconButton(
            tooltip: 'Notificaciones',
            icon: const Icon(Icons.notifications_outlined),
            onPressed: _goToMyNotifications,
          ),
          IconButton(
            tooltip: 'Mis cupones',
            icon: const Icon(Icons.local_offer_outlined),
            onPressed: _goToMyCoupons,
          ),
          IconButton(
            tooltip: 'Mis compras',
            icon: const Icon(Icons.receipt_long_outlined),
            onPressed: _goToMyPurchases,
          ),
        ],
      ),
      extendBodyBehindAppBar: true,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment(0, -1),
            end: Alignment(0, 1),
            colors: [
              Color(0xFF0B1220),
              Color(0xFF0A0F1D),
            ],
          ),
        ),
        child: _buildBody(colors),
      ),
    );
  }

  Widget _buildBody(_CellARColors colors) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 100, 24, 24),
          child: Card(
            color: colors.surface.withOpacity(0.95),
            elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.error_outline, size: 48, color: Color(0xFFFF6B6B)),
                  const SizedBox(height: 12),
                  const Text('No se pudo cargar tu perfil',
                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
                  const SizedBox(height: 6),
                  Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70)),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _fetch,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Reintentar'),
                      style: FilledButton.styleFrom(
                        backgroundColor: colors.cta,
                        foregroundColor: Colors.black,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final p = _profile!;
    return RefreshIndicator(
      onRefresh: _fetch,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, kToolbarHeight + 24, 16, 28),
        children: [
          _headerCard(p, colors),
          if (p.mustChangePassword) ...[
            const SizedBox(height: 12),
            _warningCard('Debes cambiar tu contraseña para continuar usando todas las funciones.', colors),
          ],
          const SizedBox(height: 16),
          _infoCard(p, colors),
          const SizedBox(height: 16),

          // ===== Accesos rápidos =====
          _notificationsEntryCard(colors),
          const SizedBox(height: 16),
          _couponEntryCard(colors),
          const SizedBox(height: 16),
          _purchasesEntryCard(colors),

          const SizedBox(height: 16),
          _reviewsEntryCard(colors),
          const SizedBox(height: 16,),
          _sessionCard(colors),
        ],
      ),
    );
  }

  // ——— Cards ———

  Widget _headerCard(UserProfile p, _CellARColors colors) {
    final name = p.fullName.isNotEmpty ? p.fullName : p.username;

    final avatarUrl = (p.fotoPerfilUrl != null && p.fotoPerfilUrl!.isNotEmpty)
        ? p.fotoPerfilUrl
        : (p.fotoPerfilThumb ?? '');

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: LinearGradient(
          begin: const Alignment(-1, -1),
          end: const Alignment(1, 1),
          colors: [colors.primary, colors.primaryDark],
        ),
        boxShadow: [
          BoxShadow(
            color: colors.primary.withOpacity(0.22),
            blurRadius: 24,
            spreadRadius: 1,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -10,
            bottom: -18,
            child: Opacity(
              opacity: 0.16,
              child: Icon(Icons.view_in_ar_rounded, size: 160, color: Colors.white),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                _Avatar(avatarUrl: avatarUrl, initials: _initials(name)),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 18,
                            color: Colors.white,
                          )),
                      const SizedBox(height: 4),
                      Text(p.email, style: const TextStyle(color: Colors.white70)),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          if (p.role != null && p.role!.isNotEmpty)
                            _chip(text: p.role!.toUpperCase(), colors: colors),
                          _chip(
                            text: p.isStaff ? 'STAFF' : 'USUARIO',
                            colors: colors,
                            bg: p.isStaff ? Colors.white12 : Colors.white10,
                            border: Colors.white24,
                          ),
                          _chip(
                            text: p.isActive ? 'ACTIVO' : 'INACTIVO',
                            colors: colors,
                            bg: p.isActive ? Colors.white12 : const Color(0x33FF6B6B),
                            border: p.isActive ? Colors.white24 : const Color(0x66FF6B6B),
                          ),
                        ],
                      )
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _warningCard(String text, _CellARColors colors) {
    return Card(
      color: colors.accent.withOpacity(0.12),
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: colors.accent),
            const SizedBox(width: 10),
            Expanded(child: Text(text)),
          ],
        ),
      ),
    );
  }

  Widget _infoCard(UserProfile p, _CellARColors colors) {
    return Card(
      color: colors.surface.withOpacity(0.95),
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Información', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            _row('ID', '${p.id}'),
            const Divider(height: 20, color: Colors.white12),
            _row('Usuario', p.username),
            const Divider(height: 20, color: Colors.white12),
            _row('Nombre', p.fullName),
            const Divider(height: 20, color: Colors.white12),
            _row('Email', p.email),
            if (p.role != null && p.role!.isNotEmpty) ...[
              const Divider(height: 20, color: Colors.white12),
              _row('Rol', p.role!),
            ],
          ],
        ),
      ),
    );
  }

  // Entrada a “Mis notificaciones”
  Widget _notificationsEntryCard(_CellARColors colors) {
    return Card(
      color: colors.surface.withOpacity(0.95),
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ListTile(
        onTap: _goToMyNotifications,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        leading: Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: const Color(0x333B82F6),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0x553B82F6)),
          ),
          child: const Icon(Icons.notifications_outlined, color: Color(0xFF3B82F6)),
        ),
        title: const Text('Mis notificaciones', style: TextStyle(fontWeight: FontWeight.w800)),
        subtitle: const Text('Mensajes y avisos de tu cuenta'),
        trailing: const Icon(Icons.chevron_right),
      ),
    );
  }

  // Entrada a “Mis cupones”
  Widget _couponEntryCard(_CellARColors colors) {
    return Card(
      color: colors.surface.withOpacity(0.95),
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ListTile(
        onTap: _goToMyCoupons,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        leading: Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: const Color(0x3328D9FA),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0x5528D9FA)),
          ),
          child: const Icon(Icons.local_offer_outlined, color: Color(0xFF28D9FA)),
        ),
        title: const Text('Ver mis cupones', style: TextStyle(fontWeight: FontWeight.w800)),
        subtitle: const Text('Cupones disponibles para tu cuenta'),
        trailing: const Icon(Icons.chevron_right),
      ),
    );
  }

  // Entrada a “Mis compras”
  Widget _purchasesEntryCard(_CellARColors colors) {
    return Card(
      color: colors.surface.withOpacity(0.95),
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ListTile(
        onTap: _goToMyPurchases,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        leading: Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: const Color(0x3322C55E),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0x5522C55E)),
          ),
          child: const Icon(Icons.receipt_long_outlined, color: Color(0xFF22C55E)),
        ),
        title: const Text('Mis compras', style: TextStyle(fontWeight: FontWeight.w800)),
        subtitle: const Text('Consulta tus pedidos y su estado'),
        trailing: const Icon(Icons.chevron_right),
      ),
    );
  }
    // Entrada a “Mis reseñas”
  Widget _reviewsEntryCard(_CellARColors colors) {
    return Card(
      color: colors.surface.withOpacity(0.95),
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ListTile(
        onTap: _goToMyReviews,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        leading: Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: const Color(0x33FACC15),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0x55FACC15)),
          ),
          child: const Icon(Icons.reviews_outlined, color: Color(0xFFFACC15)),
        ),
        title: const Text('Mis reseñas', style: TextStyle(fontWeight: FontWeight.w800)),
        subtitle: const Text('Ver y gestionar tus valoraciones'),
        trailing: const Icon(Icons.chevron_right),
      ),
    );
  }


  Widget _sessionCard(_CellARColors colors) {
    return Card(
      color: colors.surface.withOpacity(0.95),
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            const Icon(Icons.logout, color: Color(0xFFFF6B6B)),
            const SizedBox(width: 10),
            const Expanded(child: Text('Cerrar sesión')),
            FilledButton.tonal(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0x26FF6B6B),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: _logout,
              child: const Text('Salir'),
            ),
          ],
        ),
      ),
    );
  }

  // ——— Helpers UI ———

  Widget _row(String label, String value) {
    return Row(
      children: [
        SizedBox(width: 110, child: Text(label, style: const TextStyle(color: Colors.white70))),
        const SizedBox(width: 8),
        Expanded(child: Text(value, overflow: TextOverflow.ellipsis)),
      ],
    );
  }

  Widget _chip({
    required String text,
    required _CellARColors colors,
    Color? bg,
    Color? border,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bg ?? Colors.white12,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: border ?? Colors.white24),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.check_circle_outline, size: 14, color: colors.accent.withOpacity(0.9)),
          const SizedBox(width: 6),
          Text(text, style: const TextStyle(fontSize: 12)),
        ],
      ),
    );
  }

  String _initials(String s) {
    final parts = s.trim().split(RegExp(r'\s+'));
    final a = parts.isNotEmpty ? parts[0] : '';
    final b = parts.length > 1 ? parts[1] : '';
    final i1 = a.isNotEmpty ? a[0] : '';
    final i2 = b.isNotEmpty ? b[0] : '';
    final ini = (i1 + i2).toUpperCase();
    return ini.isEmpty ? 'U' : ini;
  }
}

class _Avatar extends StatelessWidget {
  final String? avatarUrl;
  final String initials;
  const _Avatar({required this.avatarUrl, required this.initials});

  @override
  Widget build(BuildContext context) {
    final hasImg = avatarUrl != null && avatarUrl!.isNotEmpty;
    return CircleAvatar(
      radius: 36,
      backgroundColor: Colors.white10,
      backgroundImage: hasImg ? NetworkImage(avatarUrl!) : null,
      child: hasImg ? null : Text(initials, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
    );
  }
}

/* ---------- Paleta Cell AR ---------- */
class _CellARColors {
  const _CellARColors();

  Color get primary => const Color(0xFF00C2FF);
  Color get primaryDark => const Color(0xFF0066CC);
  Color get accent => const Color(0xFFFF4D9A);
  Color get cta => const Color(0xFF00FFA3);
  Color get surface => const Color(0xFF0F172A);
}
