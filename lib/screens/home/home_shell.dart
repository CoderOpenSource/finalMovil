// lib/screens/home/home_shell.dart
import 'package:flutter/material.dart';
import 'package:sistema_creditos_app/widgets/virtual_assistant.dart';
import 'home_screen.dart';
import 'productos_screen.dart';
import '../profile/profile_view.dart';
import 'cart_screen.dart';
import '../../widgets/corner_swipe_handle.dart';
import '../../services/ventas/cart_signals.dart'; // 👈 IMPORTANTE

// 👇 nuevo import del modal de campañas
import '../../ui/marketing/campaigns_dialog.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();

  // ========= Helpers públicos =========

  /// Devuelve el state del HomeShell si existe en el árbol.
  static _HomeShellState? maybeOf(BuildContext context) {
    return context.findAncestorStateOfType<_HomeShellState>();
  }

  /// Cambia de pestaña (0:Inicio, 1:Productos, 2:Carrito, 3:Perfil)
  static void goToTab(BuildContext context, int index) {
    final s = maybeOf(context);
    if (s != null) s.goToTab(index);
  }
}

class _HomeShellState extends State<HomeShell> {
  int _current = 0;
  final _page = PageController();
  final _productsKey = GlobalKey<ProductsScreenState>();

  @override
  void initState() {
    super.initState();
    // Cargar contador al entrar a la app
    CartSignals.reload();

    // Mostrar campañas activas una vez montada la vista
    WidgetsBinding.instance.addPostFrameCallback((_) {
      showActiveCampaignsDialog(context);
    });
  }

  void _goTo(int index) {
    setState(() => _current = index);
    _page.animateToPage(
      index,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
    // Opcional: refrescar al cambiar de pestaña (por si hubo cambios en otra vista)
    if (index != 2) {
      CartSignals.reload();
    }
  }

  // ✅ método público para que hijos pidan navegar por tabs
  void goToTab(int index) => _goTo(index);

  void _goNext() {
    if (_current < 3) _goTo(_current + 1);
  }

  void _goPrev() {
    if (_current > 0) _goTo(_current - 1);
  }

  @override
  void dispose() {
    _page.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const navBg = Color(0xFF0A0F1D);
    const cyan = Color(0xFF00C2FF);
    const darkOn = Color(0xFF0A0F1D);

    Widget _withBadge(Widget icon) {
      return ValueListenableBuilder<int>(
        valueListenable: CartSignals.count,
        builder: (_, qty, __) {
          final show = qty > 0;
          // Material 3: Badge
          return Badge(
            isLabelVisible: show,
            label: show ? Text('$qty') : null,
            child: icon,
          );
        },
      );
    }

    return Scaffold(
      body: Stack(
        children: [
          PageView(
            controller: _page,
            onPageChanged: (i) => setState(() => _current = i),
            children:  [
              HomeScreen(),
              ProductsScreen(key: _productsKey),
              CartScreen(),
              ProfileView(),
            ],
          ),
          
          VirtualAssistant(
            goToTab: (index) => _goTo(index),
            navigateTo: (routeName, {arguments}) {
              // 🔎 Búsqueda (ya lo tienes)
              if (routeName == '/search') {
                final argMap = arguments as Map?;
                final q = (argMap?['q'] as String?)?.trim() ?? '';
                _goTo(1);
                if (q.isNotEmpty) {
                  _productsKey.currentState?.applyExternalSearch(q);
                }
                return;
              }

              // 🛒 NUEVO: comando de voz para agregar al carrito
              if (routeName == '/products/voice-add') {
                final argMap = arguments as Map?;
                final text = (argMap?['text'] as String?)?.trim() ?? '';
                if (text.isEmpty) return;

                // Ir a pestaña de productos
                _goTo(1);

                // Una vez pintada la pestaña, procesar el comando
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  _productsKey.currentState?.handleVoiceAddCommand(text);
                });

                return;
              }

              // Rutas "reales"
              Navigator.of(context)
                  .pushNamed(routeName, arguments: arguments);
            },
            showToast: (msg) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(msg)),
              );
            },
          ),

        ],
      ),
      bottomNavigationBar: Theme(
        data: Theme.of(context).copyWith(
          navigationBarTheme: NavigationBarThemeData(
            backgroundColor: navBg,
            indicatorColor: cyan,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            iconTheme:
                MaterialStateProperty.resolveWith<IconThemeData>((states) {
              final selected = states.contains(MaterialState.selected);
              return IconThemeData(
                  color: selected ? darkOn : Colors.white70);
            }),
            labelTextStyle:
                MaterialStateProperty.resolveWith<TextStyle>((states) {
              final selected = states.contains(MaterialState.selected);
              return TextStyle(
                color: selected ? Colors.white : Colors.white70,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              );
            }),
          ),
        ),
        child: NavigationBar(
          selectedIndex: _current,
          onDestinationSelected: _goTo,
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          backgroundColor: navBg,
          indicatorColor: cyan,
          surfaceTintColor: Colors.transparent,
          destinations: [
            const NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: 'Inicio',
            ),
            const NavigationDestination(
              icon: Icon(Icons.grid_view_outlined),
              selectedIcon: Icon(Icons.grid_view),
              label: 'Productos',
            ),
            // 👇 Carrito con badge reactivo
            NavigationDestination(
              icon: _withBadge(const Icon(Icons.shopping_cart_outlined)),
              selectedIcon:
                  _withBadge(const Icon(Icons.shopping_cart)),
              label: 'Carrito',
            ),
            const NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person),
              label: 'Perfil',
            ),
          ],
        ),
      ),
    );
  }
}
