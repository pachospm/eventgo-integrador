import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../core/api.dart';

class User {
  const User(this.id, this.name, this.email);
  final int id;
  final String name, email;
  factory User.fromJson(Object? data) {
    final json = data as Json;
    return User(
      json['id'] as int,
      json['name'] as String,
      json['email'] as String,
    );
  }
  String get firstName => name.trim().split(RegExp(r'\s+')).first;
}

class Session {
  const Session(this.token, this.user);
  final String token;
  final User user;

  // Solo se usa tras la validación del servidor, para programar el cierre
  // aunque el catálogo permanezca abierto sin hacer nuevas peticiones.
  Duration? get remaining {
    final pieces = token.split('.');
    if (pieces.length != 3) return null;
    try {
      final payload = jsonDecode(
        utf8.decode(base64Url.decode(base64Url.normalize(pieces[1]))),
      );
      if (payload case {'exp': int seconds}) {
        return Duration(
          milliseconds: seconds * 1000 - DateTime.now().millisecondsSinceEpoch,
        );
      }
    } on FormatException {
      return null;
    }
    return null;
  }
}

abstract interface class TokenStore {
  Future<String?> read();
  Future<void> write(String token);
  Future<void> clear();
}

class SecureTokenStore implements TokenStore {
  static const _key = 'eventgo.access';
  final _storage = const FlutterSecureStorage();
  @override
  Future<String?> read() => _storage.read(key: _key);
  @override
  Future<void> write(String token) => _storage.write(key: _key, value: token);
  @override
  Future<void> clear() => _storage.delete(key: _key);
}

abstract interface class AuthRepository {
  Future<Session> login(String email, String password);
  Future<Session> register(String name, String email, String password);
  Future<User> me(String token);
}

class ApiAuthRepository implements AuthRepository {
  ApiAuthRepository(this.api);
  final ApiClient api;

  Session _parseSession(Object? data) {
    final json = data as Json;
    final token = json['accessToken'] as String;
    if (token.isEmpty ||
        json['tokenType'] != 'Bearer' ||
        (json['expiresIn'] as int) <= 0) {
      throw const FormatException();
    }
    return Session(token, User.fromJson(json['user']));
  }

  @override
  Future<Session> login(String email, String password) => api.request(
    'auth/login',
    _parseSession,
    body: {'email': email.trim().toLowerCase(), 'password': password},
  );

  @override
  Future<Session> register(String name, String email, String password) =>
      api.request(
        'auth/register',
        _parseSession,
        body: {
          'name': name.trim().replaceAll(RegExp(r'\s+'), ' '),
          'email': email.trim().toLowerCase(),
          'password': password,
        },
      );

  @override
  Future<User> me(String token) =>
      api.request('auth/me', User.fromJson, token: token);
}
