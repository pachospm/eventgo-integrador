import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/api.dart';
import 'auth_repository.dart';

enum AuthState {
  initializing,
  signedOut,
  authenticating,
  authenticated,
  restoreFailed,
  clearing,
  clearFailed,
}

class AuthProvider extends ChangeNotifier {
  AuthProvider(this.repository, this.store);
  final AuthRepository repository;
  final TokenStore store;
  AuthState state = AuthState.initializing;
  Session? session;
  String? message;
  bool _disposed = false;
  Timer? _expiry;

  void _activate(Session next) {
    if (_disposed) return;
    _expiry?.cancel();
    session = next;
    final remaining = next.remaining;
    if (remaining != null) {
      _expiry = Timer(remaining, () => expire(next));
    }
    _set(AuthState.authenticated);
  }

  void _set(AuthState next, [String? error]) {
    state = next;
    message = error;
    if (!_disposed) notifyListeners();
  }

  Future<void> restore() async {
    _set(AuthState.initializing);
    try {
      final token = await store.read();
      if (token == null) {
        _set(AuthState.signedOut);
        return;
      }
      _activate(Session(token, await repository.me(token)));
    } on ApiFailure catch (e) {
      if (e == ApiFailure.expired) {
        await logout(expired: true);
      } else {
        _set(AuthState.restoreFailed, e.message);
      }
    } catch (_) {
      _set(AuthState.restoreFailed, 'No se pudo leer la sesión guardada.');
    }
  }

  Future<void> login(String email, String password) async {
    if (state != AuthState.signedOut) return;
    _set(AuthState.authenticating);
    try {
      final result = await repository.login(email, password);
      await store.write(result.token);
      _activate(result);
    } on ApiFailure catch (e) {
      _set(AuthState.signedOut, e.message);
    } catch (_) {
      _set(AuthState.signedOut, 'No pudimos guardar la sesión en este equipo.');
    }
  }

  Future<void> logout({bool expired = false}) async {
    if (state == AuthState.clearing || _disposed) return;
    _expiry?.cancel();
    session = null;
    _set(AuthState.clearing);
    try {
      await store.clear();
      _set(AuthState.signedOut, expired ? ApiFailure.expired.message : null);
    } catch (_) {
      _set(AuthState.clearFailed, 'No pudimos eliminar la sesión del equipo.');
    }
  }

  // Una petición antigua no puede invalidar al siguiente usuario.
  void expire(Session source) {
    if (identical(source, session)) logout(expired: true);
  }

  @override
  void dispose() {
    _expiry?.cancel();
    _disposed = true;
    super.dispose();
  }
}
