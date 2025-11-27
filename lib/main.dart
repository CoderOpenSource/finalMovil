// lib/main.dart
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_stripe/flutter_stripe.dart';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:sistema_creditos_app/screens/admin/reportes/admin_active_users_report_view.dart';
import 'package:sistema_creditos_app/screens/admin/reportes/admin_inventory_report_view.dart';
import 'package:sistema_creditos_app/screens/admin/reportes/admin_top_products_report_view.dart';
import 'package:sistema_creditos_app/screens/admin/reportes/sales_report_view.dart';

import 'package:sistema_creditos_app/services/core/token_storage.dart';
import 'package:sistema_creditos_app/services/users/users_api.dart';
import 'package:sistema_creditos_app/ui/notifications/push_alert.dart';
import 'package:sistema_creditos_app/ui/session/relogin_modal.dart';

import 'screens/users/login_view.dart';
import 'screens/home/home_shell.dart';
import 'views/preview_model.dart'; // opcional
import 'services/core/session_bus.dart';
import 'screens/profile/my_notifications_view.dart';

// 🆕 importa la vista de admin
import 'screens/admin/admin_home.dart';

final navigatorKey = GlobalKey<NavigatorState>();

// ===== Debug helper =====
String _ts() => DateTime.now().toIso8601String();
void _d(String msg) => debugPrint('[BOOT][${_ts()}] $msg');

/// Enrutador por rol (global) con prints
Future<void> _routeByRole({
  required GlobalKey<NavigatorState> navKey,
  required String? role,
}) async {
  _d('routeByRole() START');
  _d('role (raw) = "$role"');

  final r = (role ?? '').toLowerCase().trim();
  _d('role (normalizado) = "$r"');

  final nav = navKey.currentState;
  if (nav == null) {
    _d('ERROR: navigatorKey.currentState == null (no se puede navegar)');
    return;
  }

  // Solo por claridad: ¿qué ruta escogeremos?
  final isAdmin = r == 'admin' || r == 'administrador' || r == 'staff';
  final target = isAdmin ? '/admin' : '/home';
  _d('destino = "$target" (isAdmin=$isAdmin)');

  // Navegación
  _d('pushNamedAndRemoveUntil("$target")...');
  nav.pushNamedAndRemoveUntil(target, (route) => false);
  _d('routeByRole() DONE');
}


/// Handler top-level (background)
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  final noti = message.notification;
  print('[FCM][BACKGROUND] title="${noti?.title}", body="${noti?.body}", data=${message.data}');
}

Future<void> _initFirebaseAndFCM() async {
  // 1) Firebase
  await Firebase.initializeApp();

  // 2) Permisos
  final settings = await FirebaseMessaging.instance.requestPermission(
    alert: true, badge: true, sound: true,
    announcement: false, carPlay: false,
    criticalAlert: false, provisional: false,
  );
  print('[FCM] Notification permission status: ${settings.authorizationStatus}');

  // 3) iOS presentation
  await FirebaseMessaging.instance.setForegroundNotificationPresentationOptions(
    alert: true, badge: true, sound: true,
  );

  // 4) Token FCM
  final token = await FirebaseMessaging.instance.getToken();
  if (token != null && token.isNotEmpty) {
    try {
      await usersApi.updateFcmToken(token);
      print('[FCM] Token enviado al backend desde main.dart');
    } catch (e) {
      print('[FCM] Error al sincronizar token en arranque: $e');
    }
  }
  print('[FCM] Token: $token');

  // 5) Handlers
  // A) Foreground
  FirebaseMessaging.onMessage.listen((RemoteMessage message) async {
    final noti = message.notification;
    print('[FCM][FOREGROUND] title="${noti?.title}", body="${noti?.body}", data=${message.data}');
    final ctx = navigatorKey.currentState?.overlay?.context;
    if (ctx != null && (noti?.title != null || noti?.body != null)) {
      await showPushAlert(
        ctx,
        navigatorKey,
        PushAlertData(
          title: noti?.title ?? 'Notificación',
          body: noti?.body ?? '',
          data: message.data,
        ),
        primaryLabel: 'Ver',
        secondaryLabel: 'Cerrar',
      );
    }
  });

  // B) App en background -> usuario toca la notificación
  FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
    final noti = message.notification;
    print('[FCM][OPENED_APP_FROM_NOTIFICATION] title="${noti?.title}", body="${noti?.body}", data=${message.data}');
    navigatorKey.currentState?.pushNamed('/notifications');
  });

  // C) App lanzada desde terminada (cold start)
  final initialMsg = await FirebaseMessaging.instance.getInitialMessage();
  if (initialMsg != null) {
    final noti = initialMsg.notification;
    print('[FCM][LAUNCHED_FROM_TERMINATED_NOTIFICATION] title="${noti?.title}", body="${noti?.body}", data=${initialMsg.data}');
    WidgetsBinding.instance.addPostFrameCallback((_) {
      navigatorKey.currentState?.pushNamed('/notifications');
    });
  }

  // D) Background handler
  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 0) .env + Stripe
  await dotenv.load(fileName: ".env");
  final publishableKey = dotenv.env['STRIPE_PUBLISHABLE_KEY'];
  if (publishableKey == null || publishableKey.isEmpty) {
    throw Exception('Falta STRIPE_PUBLISHABLE_KEY en .env');
  }
  Stripe.publishableKey = publishableKey;
  await Stripe.instance.applySettings();

  // 1) Firebase + FCM
  await _initFirebaseAndFCM();

  // 2) Hook global de sesión expirada (401)
  sessionBus.onExpired(() async {
    final ctx = navigatorKey.currentState?.overlay?.context;
    if (ctx == null) return;
    await showSessionExpiredDialog(ctx, force: true);
  });

  // 3) Arranca
  runApp(const CreditosMusicalesApp());
}

class CreditosMusicalesApp extends StatelessWidget {
  const CreditosMusicalesApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      title: 'E-commerce Cell AR',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF6E56CF),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFF0F0B1A),
      ),
      home: const _BootGate(),
      routes: {
        '/login': (_) => const LoginView(),
        '/home': (_) => const HomeShell(),
        '/admin': (_) => const AdminHome(),      // 🆕 ruta admin
        '/ar': (_) => const ARPreviewView(),
        '/notifications': (_) => const MyNotificationsView(),
        '/admin/reportes/ventas-fecha': (_) => const AdminSalesReportView(),
        '/admin/reportes/top-productos': (_) => const AdminTopProductsReportView(),
        '/admin/reportes/inventario-actual': (_) => const AdminInventoryReportView(),
        '/admin/reportes/usuarios-activos': (_) => const AdminActiveUsersReportView(),
      },
    );
  }
}

/// Boot gate:
/// - Si no hay tokens -> /login
/// - Si hay tokens -> usa usuario cacheado y enruta por rol
class _BootGate extends StatefulWidget {
  const _BootGate();

  @override
  State<_BootGate> createState() => _BootGateState();
}

class _BootGateState extends State<_BootGate> {
  @override
  void initState() {
    super.initState();
    _decide();
  }

  Future<void> _decide() async {
    final hasSession = await _hasValidSession();
    if (!mounted) return;

    if (!hasSession) {
      navigatorKey.currentState?.pushNamedAndRemoveUntil('/login', (r) => false);
      return;
    }

    // 1) Enruta por rol usando SOLO cache (rápido, sin pegar al back)
    final cached = await usersApi.getMineFromStorage(); // <-- tu helper en UsersApi
    await _routeByRole(navKey: navigatorKey, role: cached?.role);

    // 2) (Opcional) Refrescar en segundo plano para mantener cache al día:
    //    Si quieres re-enrutar por cambios de rol, descomenta el _routeByRole de abajo.
    try {
      final fresh = await usersApi.me();         // pega a /me
      await usersApi.saveUserToStorage(fresh);   // actualiza cache
      // await _routeByRole(navKey: navigatorKey, role: fresh.role);
    } catch (_) {
      // Ignorar: ya navegaste con cache
    }
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: CircularProgressIndicator()),
    );
  }
}

/// ¿Hay tokens?
Future<bool> _hasValidSession() async {
  try {
    final storage = TokenStorage();
    final access = await storage.getAccessToken();
    final refresh = await storage.getRefreshToken();
    return (access != null && access.isNotEmpty) ||
           (refresh != null && refresh.isNotEmpty);
  } catch (_) {
    return false;
  }
}
