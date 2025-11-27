typedef VoidCallback = void Function();

/// Bus simple para avisar "requiere autenticación" (401)
class SessionBus {
  final List<VoidCallback> _onExpired = [];

  void onExpired(VoidCallback cb) {
    _onExpired.add(cb);
  }

  void triggerExpired() {
    for (final cb in List<VoidCallback>.from(_onExpired)) {
      try { cb(); } catch (_) {}
    }
  }
}

final sessionBus = SessionBus();
