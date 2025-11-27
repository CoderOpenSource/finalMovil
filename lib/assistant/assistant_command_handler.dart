// lib/assistant/assistant_command_handler.dart
import 'package:flutter/material.dart';

typedef GoToTab = void Function(int index);
typedef NavigateTo = void Function(String routeName, {Object? arguments});
typedef ShowAssistantToast = void Function(String message);

/// Maneja un comando de texto del asistente.
/// Devuelve el mensaje que el bot debería responder al usuario.
String? handleAssistantCommand(
  String rawText, {
  GoToTab? goToTab,
  NavigateTo? navigateTo,
  ShowAssistantToast? showToast,
}) {
  final text = rawText.trim();
  if (text.isEmpty) return null;

  final t = text.toLowerCase();
  void toast(String msg) => showToast?.call(msg);

  // ========= Helpers de navegación =========

  // Estas 4 usan SOLO tabs porque estamos dentro del HomeShell
  void goHome() {
    if (goToTab != null) {
      goToTab(0); // Inicio
    }
  }

  void goProducts() {
    if (goToTab != null) {
      goToTab(1); // Productos
    }
  }

  void goCart() {
    if (goToTab != null) {
      goToTab(2); // Carrito
    }
  }

  void goProfile() {
    if (goToTab != null) {
      goToTab(3); // Perfil
    }
  }

  // Estas ya sí son rutas “externas” (si las registras en main.dart)
  void goCheckout() {
    if (navigateTo != null) {
      navigateTo('/checkout');
    } else {
      toast('Más adelante podré llevarte al checkout desde aquí.');
    }
  }

  void goHelp() {
    if (navigateTo != null) {
      navigateTo('/help');
    } else {
      toast('Más adelante tendremos una sección de ayuda dedicada.');
    }
  }

  void goOffers() {
    // Por ahora lo mandamos a la pestaña de productos
    goProducts();
  }

  void goSearch(String query) {
    final q = query.trim();
    if (q.isEmpty) {
      toast('¿Qué producto quieres buscar?');
      return;
    }

    if (navigateTo != null) {
      // 🔹 OJO: en HomeShell vamos a interceptar esta ruta '/search'
      //        para abrir la pestaña de productos y aplicar la búsqueda.
      navigateTo('/search', arguments: {'q': q});
    } else {
      // Fallback: solo cambiar a productos
      goProducts();
    }
    toast('Buscando: “$q”');
  }

  // 🔹 NUEVO: enviar comandos tipo "agrega X" a ProductsScreen
  void goVoiceAddToCart(String raw) {
    if (navigateTo != null) {
      // En HomeShell interceptas '/products/voice-add'
      // y llamas a ProductsScreenState.handleVoiceAddCommand(raw)
      navigateTo('/products/voice-add', arguments: {'text': raw});
    } else {
      // Fallback: al menos abre el carrito
      goCart();
    }
  }

  // ========= 1) Navegación general =========

  // Inicio
  if (t == 'inicio' ||
      t == 'ir al inicio' ||
      t == 'volver al inicio' ||
      t.contains('página principal') ||
      t.contains('pagina principal') ||
      t.contains('home')) {
    goHome();
    return 'Volviendo al inicio.';
  }

  // Productos / Catálogo
  if (t == 'productos' ||
      t == 'ver productos' ||
      t == 'abrir productos' ||
      t == 'catálogo' ||
      t == 'catalogo' ||
      t == 'ver catálogo' ||
      t == 'ver catalogo' ||
      t.contains('catálogo de productos') ||
      t.contains('catalogo de productos') ||
      t.contains('lista de productos') ||
      t.contains('ver el catálogo') ||
      t.contains('ver el catalogo')) {
    goProducts();
    return 'Abriendo el catálogo de productos.';
  }

  // Ofertas
  if (t.contains('ofertas') ||
      t.contains('promociones') ||
      t.contains('descuentos')) {
    goOffers();
    return 'Abriendo la sección de ofertas y descuentos.';
  }

  // Ayuda
  if (t.contains('ayuda') ||
      t.contains('soporte') ||
      t.contains('contacto') ||
      t.contains('necesito ayuda')) {
    goHelp();
    return 'Abriendo la sección de ayuda.';
  }

  // Perfil
  if (t.contains('mi perfil') ||
      t == 'perfil' ||
      t.contains('mi cuenta') ||
      t == 'cuenta' ||
      t.contains('configuración de cuenta') ||
      t.contains('configuracion de cuenta')) {
    goProfile();
    return 'Abriendo tu perfil.';
  }

  // Checkout / pagar
  if (t.contains('tramitar pedido') ||
      t.contains('ir a pagar') ||
      t.contains('finalizar compra') ||
      t.contains('confirmar compra') ||
      t.contains('proceder al pago') ||
      t.contains('proceder a pagar')) {
    goCheckout();
    return 'Llevándote al proceso de pago.';
  }

  // Carrito
  if ((t.contains('ver') || t.contains('abrir') || t.contains('ir a')) &&
      t.contains('carrito')) {
    goCart();
    return 'Abriendo tu carrito de compras.';
  }

  // ========= 2) Búsqueda de productos =========

  // "buscar X", "busca X", "búscame X", "buscame X"
  if (t.startsWith('buscar ') ||
      t.startsWith('busca ') ||
      t.startsWith('búscame ') ||
      t.startsWith('buscame ')) {
    final query = text.split(RegExp(r'\s+')).skip(1).join(' ').trim();
    goSearch(query);
    return query.isEmpty ? '¿Qué producto quieres buscar?' : 'Buscando $query.';
  }

  // "quiero ver X"
  if (t.startsWith('quiero ver ')) {
    final query = text
        .replaceFirst(RegExp(r'^quiero ver\s+', caseSensitive: false), '')
        .trim();
    if (query.isNotEmpty) {
      goSearch(query);
      return 'Te muestro opciones para "$query".';
    }
  }

  // "muéstrame X"
  if (t.startsWith('muéstrame ') || t.startsWith('muestrame ')) {
    final query = text
        .replaceFirst(RegExp(r'^mu(é|e)strame\s+', caseSensitive: false), '')
        .trim();
    if (query.isNotEmpty) {
      goSearch(query);
      return 'Buscando "$query".';
    }
  }

  // "ver X" pero no carrito/perfil/etc. ni productos / catálogo
  if (t.startsWith('ver ') &&
      !t.contains('carrito') &&
      !t.contains('perfil') &&
      !t.contains('cuenta') &&
      !t.contains('ofertas') &&
      !t.contains('promociones') &&
      !t.contains('productos') &&
      !t.contains('catalogo') &&
      !t.contains('catálogo')) {
    final query = text
        .replaceFirst(RegExp(r'^ver\s+', caseSensitive: false), '')
        .trim();
    if (query.isNotEmpty) {
      goSearch(query);
      return 'Buscando "$query".';
    }
  }

  // "quiero comprar X"
  if (t.startsWith('quiero comprar ')) {
    final query = text
        .replaceFirst(RegExp(r'^quiero comprar\s+', caseSensitive: false), '')
        .trim();
    if (query.isNotEmpty) {
      goSearch(query);
      return 'Buscando "$query" para comprar.';
    }
  }

  // ========= 3) Comandos de agregar al carrito =========
  if (t.contains('agrega') ||
      t.contains('agregar') ||
      t.contains('añade') ||
      t.contains('añadir')) {
    // Enviamos TODO el texto al handler de productos
    goVoiceAddToCart(text);
    return 'Voy a intentar agregar ese producto al carrito 🛒.';
  }

  // ========= 4) Fallback =========
  return 'Comando recibido, pero no lo entendí bien 🤔.\n'
      'Prueba con: “Ver carrito”, “Ver ofertas”, “Ir al inicio” o '
      '“Buscar laptops Lenovo”.';
}
