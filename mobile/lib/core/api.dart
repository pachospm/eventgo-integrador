import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

Uri get apiBaseUrl {
  const value = String.fromEnvironment('API_BASE_URL');
  final host = Platform.isAndroid ? '10.0.2.2' : '127.0.0.1';
  final url = Uri.parse(value.isEmpty ? 'http://$host:3000/api/v1' : value);
  if (url.host.isEmpty ||
      url.userInfo.isNotEmpty ||
      url.hasQuery ||
      url.hasFragment ||
      !(url.scheme == 'https' || (kDebugMode && url.scheme == 'http'))) {
    throw StateError('Configura API_BASE_URL. HTTP solo se admite en debug.');
  }
  return url;
}

enum ApiFailure implements Exception {
  credentials('Correo o contraseña incorrectos.'),
  accountExists('Este correo ya está registrado. Inicia sesión con tu cuenta.'),
  expired('Tu sesión venció. Inicia sesión de nuevo.'),
  network('No pudimos conectar. Revisa tu conexión.'),
  timeout('La conexión tardó demasiado. Inténtalo de nuevo.'),
  limited('Demasiados intentos. Espera un minuto.'),
  invalid('Revisa los datos ingresados.'),
  service('El servicio no está disponible. Inténtalo más tarde.'),
  format('Recibimos datos inesperados del servidor.');

  const ApiFailure(this.message);
  final String message;
}

typedef Json = Map<String, dynamic>;

class ApiClient {
  ApiClient(this.base, this.client);
  final Uri base;
  final http.Client client;

  Future<T> request<T>(
    String path,
    T Function(Object?) parse, {
    String? token,
    Json? body,
    Map<String, String>? query,
  }) async {
    final url = base.replace(
      path: '${base.path.replaceFirst(RegExp(r'/+$'), '')}/$path',
      queryParameters: query,
    );
    final headers = {
      'Accept': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
      if (body != null) 'Content-Type': 'application/json',
    };
    try {
      final response =
          await (body == null
                  ? client.get(url, headers: headers)
                  : client.post(url, headers: headers, body: jsonEncode(body)))
              .timeout(const Duration(seconds: 12));
      switch (response.statusCode) {
        case 200:
        case 201:
          return parse(jsonDecode(utf8.decode(response.bodyBytes)));
        case 400:
          throw ApiFailure.invalid;
        case 401:
          throw token == null ? ApiFailure.credentials : ApiFailure.expired;
        case 409:
          throw path == 'auth/register'
              ? ApiFailure.accountExists
              : ApiFailure.invalid;
        case 429:
          throw ApiFailure.limited;
        default:
          throw ApiFailure.service;
      }
    } on TimeoutException {
      throw ApiFailure.timeout;
    } on http.ClientException {
      throw ApiFailure.network;
    } on IOException {
      throw ApiFailure.network;
    } on FormatException {
      throw ApiFailure.format;
    } on TypeError {
      throw ApiFailure.format;
    }
  }

  void close() => client.close();
}
