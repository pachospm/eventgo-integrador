import 'dart:async';
import 'dart:convert';

import 'package:eventgo/auth/auth_provider.dart';
import 'package:eventgo/auth/auth_repository.dart';
import 'package:eventgo/core/api.dart';
import 'package:eventgo/events/events_provider.dart';
import 'package:eventgo/events/events_repository.dart';
import 'package:eventgo/events/models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'fakes.dart';

void main() {
  setUpAll(() => initializeDateFormatting('es_CO'));
  test(
    'el catálogo se cierra al vencer el JWT aunque no haya más peticiones',
    () async {
      final claims = base64Url.encode(utf8.encode('{"exp":1}'));
      final store = MemoryStore()..token = 'header.$claims.signature';
      final auth = AuthProvider(FakeAuth(), store);
      addTearDown(auth.dispose);
      await auth.restore();
      await Future<void>.delayed(Duration.zero);
      expect(auth.session, isNull);
      expect(store.token, isNull);
      expect(auth.message, ApiFailure.expired.message);
    },
  );

  test('COP enteros, gratuidad y cambio de día en Bogotá', () {
    expect(event(1).price, r'$85.000');
    expect(event(1, price: 0).price, 'Gratis');
    expect(event(1).date, '31 dic · 19:10');
    expect(() => event(1, price: -1), throwsFormatException);
  });

  test(
    'HTTP construye la URI y el contrato, sin alterar la contraseña',
    () async {
      final api = ApiClient(
        Uri.parse('https://example.org/api/v1/'),
        MockClient((request) async {
          if (request.method == 'POST') {
            expect(request.headers.containsKey('Authorization'), isFalse);
            expect(jsonDecode(request.body), {
              'email': 'a@b.co',
              'password': ' clave ',
            });
            return http.Response('', 401);
          }
          expect(request.url.path, '/api/v1/events');
          expect(request.url.queryParameters['search'], 'Rock & pop');
          expect(request.headers['Authorization'], 'Bearer demo');
          return http.Response(
            '{"data":[],"meta":{"page":1,"totalPages":0}}',
            200,
          );
        }),
      );
      addTearDown(api.close);
      await expectLater(
        ApiAuthRepository(api).login(' A@B.co ', ' clave '),
        throwsA(ApiFailure.credentials),
      );
      final page = await ApiEventsRepository(
        api,
        'demo',
      ).events(search: 'Rock & pop');
      expect(page.items, isEmpty);
    },
  );

  test(
    'registro normaliza el nombre y correo, recibe 201 y reconoce duplicados',
    () async {
      var calls = 0;
      final secret = ' ${'x' * 8} ';
      final api = ApiClient(
        Uri.parse('https://example.org/api/v1/'),
        MockClient((request) async {
          expect(request.method, 'POST');
          expect(request.url.path, '/api/v1/auth/register');
          expect(request.headers.containsKey('Authorization'), isFalse);
          expect(jsonDecode(request.body), {
            'name': 'Ana Ruiz',
            'email': 'ana@example.test',
            'password': secret,
          });
          if (++calls > 1) return http.Response('', 409);
          return http.Response(
            jsonEncode({
              'accessToken': 'new-token',
              'tokenType': 'Bearer',
              'expiresIn': 900,
              'user': {
                'id': 7,
                'name': 'Ana Ruiz',
                'email': 'ana@example.test',
              },
            }),
            201,
          );
        }),
      );
      addTearDown(api.close);
      final repo = ApiAuthRepository(api);
      Future<Session> register() =>
          repo.register(' Ana   Ruiz ', ' Ana@Example.Test ', secret);
      final session = await register();
      expect(session.token, 'new-token');
      expect(session.user.name, 'Ana Ruiz');
      await expectLater(register(), throwsA(ApiFailure.accountExists));
    },
  );

  test(
    'avisa si la cuenta se creó y el equipo no pudo guardar la sesión',
    () async {
      final store = MemoryStore()..fail = true;
      final auth = AuthProvider(FakeAuth(), store);
      addTearDown(auth.dispose);
      await auth.restore();
      final message = await auth.register('Ana', user.email, 'a' * 8);
      expect(message, contains('Tu cuenta se creó'));
      expect(auth.state, AuthState.signedOut);
      expect(auth.session, isNull);
      expect(store.token, isNull);
    },
  );

  for (final (code, failure) in [
    (401, ApiFailure.expired),
    (429, ApiFailure.limited),
    (503, ApiFailure.service),
    (200, ApiFailure.format),
  ]) {
    test('HTTP $code produce $failure', () async {
      final api = ApiClient(
        Uri.parse('https://example.org'),
        MockClient((_) async => http.Response('html', code)),
      );
      addTearDown(api.close);
      await expectLater(ApiAuthRepository(api).me('token'), throwsA(failure));
    });
  }

  test('sin red conserva token, reintenta, distingue 401 y protege la sesión nueva', () async {
    final store = MemoryStore()..token = 'anterior';
    final repo = FakeAuth()..error = ApiFailure.timeout;
    final auth = AuthProvider(repo, store);
    addTearDown(auth.dispose);
    await auth.restore();
    expect(auth.state, AuthState.restoreFailed);
    expect(store.token, 'anterior');
    repo.error = null;
    await auth.restore();
    final first = auth.session!;
    expect(first.user.name, user.name);
    await auth.logout();
    expect(store.token, isNull);
    await auth.login('a', 'b');
    auth.expire(first);
    expect(auth.state, AuthState.authenticated);
    final afterRestart = AuthProvider(repo, store);
    addTearDown(afterRestart.dispose);
    repo.error = ApiFailure.expired;
    await afterRestart.restore();
    expect(afterRestart.state, AuthState.signedOut);
    expect(store.token, isNull);
  });

  test(
    'un fallo de almacenamiento impide entrar o dar por concluida la salida',
    () async {
      final store = MemoryStore()..fail = true;
      final auth = AuthProvider(FakeAuth(), store);
      addTearDown(auth.dispose);
      await auth.restore();
      await auth.login('a', 'b');
      expect(auth.session, isNull);
      expect(auth.state, AuthState.signedOut);
      store.fail = false;
      await auth.login('a', 'b');
      store.fail = true;
      await auth.logout();
      expect(auth.state, AuthState.clearFailed);
      expect(auth.session, isNull);
    },
  );

  test('paginación, refresh, errores parciales y expiración', () async {
    final repo = FakeEvents();
    var expired = false;
    final events = EventsProvider(repo, () => expired = true);
    addTearDown(events.dispose);
    await events.refresh();
    await Future.wait([events.more(), events.more()]);
    expect(events.items.map((e) => e.id), [1, 2, 3]);
    expect(events.hasMore, isFalse);
    repo.error = ApiFailure.network;
    await events.refresh();
    expect(events.items, hasLength(3));
    expect(events.featured, hasLength(2));
    expect(events.listError, isNotNull);
    repo.error = null;
    await events.refresh();
    expect(events.items, hasLength(2));
    expect(events.listError, isNull);
    repo.error = ApiFailure.expired;
    await events.more();
    expect(expired, isTrue);
  });

  test('descarta respuestas tardías incluso antes del debounce', () async {
    final repo = SlowRepository();
    final events = EventsProvider(repo, () => fail('sesión válida'));
    addTearDown(events.dispose);
    events.filter('a', 1, immediate: true);
    events.filter('ab', 1);
    repo.first.complete(EventPage([event(1)], 1, 1));
    await Future<void>.delayed(Duration.zero);
    expect(events.items, isEmpty);
    events.filter('abc', 2, immediate: true);
    await Future<void>.delayed(Duration.zero);
    expect(events.items.single.id, 2);
  });
}

class SlowRepository extends FakeEvents {
  final first = Completer<EventPage>();
  @override
  Future<EventPage> events({
    int page = 1,
    String search = '',
    int? categoryId,
    bool featured = false,
  }) async {
    if (search == 'a') return first.future;
    return EventPage([event(categoryId!)], 1, 1);
  }
}
