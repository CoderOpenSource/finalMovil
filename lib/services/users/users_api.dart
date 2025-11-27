import 'dart:convert';

import '../core/api_client.dart';
import '../core/token_storage.dart';

/// =======================
/// Modelo de Usuario
/// =======================
class UserProfile {
  final int id;
  final String username;
  final String firstName;
  final String lastName;
  final String email;
  final bool isActive;
  final bool isStaff;
  final String? role;
  final bool mustChangePassword;
  final String? fotoPerfilUrl;   // url grande o única
  final String? fotoPerfilThumb; // si la tuvieras

  const UserProfile({
    required this.id,
    required this.username,
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.isActive,
    required this.isStaff,
    required this.mustChangePassword,
    this.role,
    this.fotoPerfilUrl,
    this.fotoPerfilThumb,
  });

  String get fullName {
    final n = '${firstName.trim()} ${lastName.trim()}'.trim();
    return n.isEmpty ? username : n;
  }

  /// Crea el modelo desde un mapa **normalizado** (ver `_normalizeUserMap`).
  factory UserProfile.fromMap(Map<String, dynamic> m) {
    return UserProfile(
      id: (m['id'] as num).toInt(),
      username: (m['username'] ?? '') as String,
      firstName: (m['first_name'] ?? '') as String,
      lastName: (m['last_name'] ?? '') as String, // puede venir vacío
      email: (m['email'] ?? '') as String,

      // Defaults por si el backend no los envía
      isActive: (m['is_active'] ?? true) as bool,
      isStaff: (m['is_staff'] ?? false) as bool,
      mustChangePassword: (m['must_change_password'] ?? false) as bool,

      role: m['role'] as String?,

      // Foto: acepta 'foto_perfil_url' o 'foto_perfil'
      fotoPerfilUrl: (m['foto_perfil_url'] ?? m['foto_perfil']) as String?,
      fotoPerfilThumb: m['foto_perfil_thumb'] as String?,
    );
  }
}

/// =======================
/// API de Usuarios
/// =======================
class UsersApi {
  final TokenStorage _storage;
  UsersApi({TokenStorage? storage}) : _storage = storage ?? TokenStorage();

  /// =======================
  /// AUTH
  /// =======================

  /// POST /login/
  /// Backend actual devuelve { refresh, access, user_data:{...} }
  /// (pero soportamos también { refresh, access, user:{...} })
  Future<Map<String, dynamic>> login({
    String? email,            // <-- tu LoginView usa 'email' + 'password'
    String? usernameOrEmail,  // toleramos si en algún frontend se envía esto
    required String password,
  }) async {
    final body = <String, dynamic>{
      if (email != null && email.isNotEmpty) 'email': _normalizeEmail(email),
      if (usernameOrEmail != null && usernameOrEmail.isNotEmpty)
        'username_or_email': usernameOrEmail,
      'password': password,
    };

    try {
      final res = await api.post('/login/', body: body) as Map;

      final access = res['access'] as String?;
      final refresh = res['refresh'] as String?;
      if (access == null || refresh == null) {
        throw Exception('Respuesta inválida: faltan tokens');
      }

      // Tolerante: user_data || user
      final rawUser = (res['user_data'] ?? res['user']) as Map?;
      final normalizedUser =
          rawUser != null ? _normalizeUserMap(rawUser.cast<String, dynamic>()) : null;

      // Guardamos sesión (tokens + user normalizado si existe)
      await _storage.saveSession(
        access: access,
        refresh: refresh,
        user: normalizedUser,
      );

      return {
        'access': access,
        'refresh': refresh,
        'user': normalizedUser, // ya normalizado
      };
    } catch (e, st) {
      dynamic status;
      dynamic bodyText;
      try {
        final err = e as dynamic;
        status = err.statusCode ?? err.status;
        bodyText = err.body ?? err.data ?? err.message;
        if (bodyText is List<int>) bodyText = utf8.decode(bodyText);
        if (bodyText is Map || bodyText is List) bodyText = jsonEncode(bodyText);
      } catch (_) {}
      print('[LOGIN][ERROR] status=$status body=$bodyText error=$e');
      print('[LOGIN][STACK] $st');
      rethrow;
    }
  }

  /// GET /me
  /// Tolerante: acepta { user:{...} } o { user_data:{...} } o el usuario plano.
  Future<UserProfile> me() async {
    final res = await api.get('/me') as Map;

    // Intentamos varias formas comunes
    final dynamic candidate =
        res['user'] ?? res['user_data'] ?? res; // si viniera plano

    if (candidate is! Map) {
      throw Exception('Respuesta /me inválida: $res');
    }

    final normalized = _normalizeUserMap(candidate.cast<String, dynamic>());
    return UserProfile.fromMap(normalized);
  }

  /// ✅ GET /usuarios/<id>
  /// Soporta respuesta plana o envuelta.
  Future<UserProfile> getById(int id) async {
    final res = await api.get('/usuarios/$id') as Map;

    final dynamic candidate =
        res['user'] ?? res['user_data'] ?? res; // cubrir variantes
    if (candidate is! Map) {
      throw Exception('Respuesta /usuarios/$id inválida: $res');
    }

    final normalized = _normalizeUserMap(candidate.cast<String, dynamic>());
    return UserProfile.fromMap(normalized);
  }

  /// Azúcar sintáctico si quieres dejar explícito "mi perfil por id".
  Future<UserProfile> getMine({required int id}) => getById(id);

  /// Cierra sesión local: limpia tokens y user.
  Future<void> logout() async {
    await _storage.clearSession();
  }

  // =======================
  // PERFIL "MÍO"
  // =======================

  /// Lee el usuario cacheado (rápido, sin pegar a la API).
  Future<UserProfile?> getMineFromStorage() async {
    final m = await _storage.getUser(); // viene de TokenStorage
    if (m == null) return null;
    final norm = _normalizeUserMap(Map<String, dynamic>.from(m));
    return UserProfile.fromMap(norm);
  }

  /// Guarda un perfil tipado en el storage (para mantener cache actualizado).
  Future<void> saveUserToStorage(UserProfile u) async {
    await _storage.updateUser({
      'id': u.id,
      'username': u.username,
      'first_name': u.firstName,
      'last_name': u.lastName,
      'email': u.email,
      'is_active': u.isActive,
      'is_staff': u.isStaff,
      'must_change_password': u.mustChangePassword,
      'role': u.role,
      'foto_perfil_url': u.fotoPerfilUrl,
      'foto_perfil_thumb': u.fotoPerfilThumb,
    });
  }

  /// =======================
  /// REGISTRO DE CLIENTES
  /// =======================

  /// POST /registro/cliente/
  /// Crea user inactivo + envía código (o reenvía si ya existía inactivo).
  ///
  /// Devuelve: { "message": "...", "email": "..." }
  Future<Map<String, dynamic>> registerClient({
    required String email,
    required String username,
    required String password,
    String? firstName,
    String? lastName,
    String? ci,
    String? celular,
    String? direccion,
  }) async {
    final body = <String, dynamic>{
      'email': _normalizeEmail(email),
      'username': username.trim(),
      'password': password,
      if (firstName != null) 'first_name': firstName,
      if (lastName != null) 'last_name': lastName,
      if (ci != null) 'ci': ci,
      if (celular != null) 'celular': celular,
      if (direccion != null) 'direccion': direccion,
    };

    try {
      final res = await api.post('/registro/cliente/', body: body) as Map;
      return {
        'message': (res['message'] ?? 'Registro procesado') as String,
        'email': (res['email'] ?? body['email']) as String,
      };
    } catch (e) {
      _logHttpError('REGISTER', e);
      rethrow;
    }
  }

  /// POST /verificar-codigo/
  /// Verifica el código recibido por correo.
  /// Devuelve true si fue verificado correctamente.
  Future<bool> verifyCode({
    required String email,
    required String codigo,
  }) async {
    final body = <String, dynamic>{
      'email': _normalizeEmail(email),
      'codigo': codigo.trim(),
    };

    try {
      final res = await api.post('/verificar-codigo/', body: body) as Map;
      return (res['message'] as String?)?.isNotEmpty == true;
    } catch (e) {
      _logHttpError('VERIFY', e);
      rethrow;
    }
  }

  /// POST /reenviar-codigo/
  /// Reenvía el código de verificación.
  /// Devuelve true si se reenvió correctamente.
  ///
  /// Si el backend responde 429 (cooldown), caerá al catch: maneja el error en UI.
  Future<bool> resendCode({required String email}) async {
    final body = <String, dynamic>{'email': _normalizeEmail(email)};

    try {
      final res = await api.post('/reenviar-codigo/', body: body) as Map;
      return (res['message'] as String?)?.isNotEmpty == true;
    } catch (e) {
      _logHttpError('RESEND', e);
      rethrow;
    }
  }

  /// POST /eliminar-registro/
  /// Elimina el usuario inactivo (pendiente) por email.
  /// Devuelve true si lo elimina (200). Si ya estaba verificado, 400.
  Future<bool> deletePendingRegistration({required String email}) async {
    final body = <String, dynamic>{'email': _normalizeEmail(email)};

    try {
      final res = await api.post('/eliminar-registro/', body: body) as Map;
      return (res['message'] as String?)?.isNotEmpty == true;
    } catch (e) {
      _logHttpError('DELETE_PENDING', e);
      rethrow;
    }
  }

  /// POST /actualizar-fcm/
  /// Guarda/actualiza el token FCM del usuario autenticado.
  Future<void> updateFcmToken(String fcmToken) async {
    final body = <String, dynamic>{'fcm_token': fcmToken};
    try {
      await api.post('/actualizar-fcm/', body: body);
    } catch (e) {
      _logHttpError('UPDATE_FCM', e);
      rethrow;
    }
  }
  /// ----- Recuperar contraseña -----

  /// POST /password/solicitar-reset/
  Future<void> requestPasswordReset(String email) async {
    final body = {
      'email': email.trim(),
    };
    try {
      await api.post('/password/solicitar-reset/', body: body);
    } catch (e) {
      _logHttpError('FORGOT_PASSWORD', e);
      rethrow;
    }
  }

  /// POST /password/confirmar-reset/
  Future<void> confirmPasswordReset({
    required String email,
    required String codigo,
    required String newPassword,
  }) async {
    final body = {
      'email': email.trim(),
      'codigo': codigo.trim(),
      'new_password': newPassword,
    };
    try {
      await api.post('/password/confirmar-reset/', body: body);
    } catch (e) {
      _logHttpError('RESET_PASSWORD', e);
      rethrow;
    }
  }

  /// =======================
  /// Helpers internos
  /// =======================

  String _normalizeEmail(String email) => email.trim().toLowerCase();

  /// Normaliza el mapa del usuario para que el cliente siempre
  /// maneje las mismas claves (first_name, last_name, foto_perfil_url, etc.)
  Map<String, dynamic> _normalizeUserMap(Map<String, dynamic> m) {
    final out = <String, dynamic>{}..addAll(m);

    // Asegurar claves faltantes
    out['first_name'] = out['first_name'] ?? '';
    out['last_name'] = out['last_name'] ?? '';
    out['is_active'] = out['is_active'] ?? true;
    out['is_staff'] = out['is_staff'] ?? false;
    out['must_change_password'] = out['must_change_password'] ?? false;

    // Fotos: si solo viene 'foto_perfil', mapear a 'foto_perfil_url'
    if (out['foto_perfil_url'] == null && out['foto_perfil'] != null) {
      out['foto_perfil_url'] = out['foto_perfil'];
    }

    // Role ya viene como 'role' en tu LoginView.
    return out;
  }

  void _logHttpError(String tag, Object e) {
    try {
      final err = e as dynamic;
      var status = err.statusCode ?? err.status;
      var bodyText = err.body ?? err.data ?? err.message;
      if (bodyText is List<int>) bodyText = utf8.decode(bodyText);
      if (bodyText is Map || bodyText is List) bodyText = jsonEncode(bodyText);
      // ignore: avoid_print
      print('[$tag][ERROR] status=$status body=$bodyText error=$e');
    } catch (_) {
      // ignore: avoid_print
      print('[$tag][ERROR] error=$e');
    }
  }
}

final usersApi = UsersApi();
