import 'package:flutter/material.dart';
import '../services/core/token_storage.dart';
import '../screens/users/login_view.dart';
import '../screens/home/home_shell.dart';

class AppGate extends StatefulWidget {
  const AppGate({super.key});

  @override
  State<AppGate> createState() => _AppGateState();
}

class _AppGateState extends State<AppGate> {
  final _storage = TokenStorage();
  Future<bool>? _hasToken;

  @override
  void initState() {
    super.initState();
    _hasToken = _checkToken();
  }

  Future<bool> _checkToken() async {
    final access = await _storage.getAccessToken();
    // Si quieres, aquí podrías validar expiración decodificando el JWT.
    return access != null && access.isNotEmpty;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _hasToken,
      builder: (context, snap) {
        if (!snap.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final logged = snap.data ?? false;
        return logged ? const HomeShell() : const LoginView();
      },
    );
  }
}
