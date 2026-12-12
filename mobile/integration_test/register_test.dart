import 'dart:convert';
import 'dart:math';

import 'package:eventgo/core/api.dart';
import 'package:eventgo/main.dart' as app;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'Registro, catálogo y nuevo inicio de sesión con la misma cuenta',
    (tester) async {
      if (!{'127.0.0.1', '10.0.2.2'}.contains(apiBaseUrl.host) ||
          apiBaseUrl.port != 3012) {
        fail('Usa la API de prueba de EventGo en el puerto 3012.');
      }
      final random = Random.secure();
      final secret = base64Url.encode(
        List.generate(18, (_) => random.nextInt(256)),
      );
      final address =
          'registro-${DateTime.now().microsecondsSinceEpoch}@example.test';
      final menu = find.byTooltip('Menú de usuario');
      final email = find.byKey(const Key('email'));
      final password = find.byKey(const Key('password'));
      final submit = find.byKey(const Key('submit'));

      Future<void> waitFor(Finder target) async {
        for (var i = 0; i < 100 && target.evaluate().isEmpty; i++) {
          await tester.pump(const Duration(milliseconds: 150));
        }
        expect(target, findsWidgets);
        await tester.pumpAndSettle();
      }

      Future<void> tap(Finder target) async {
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pumpAndSettle();
        await tester.ensureVisible(target);
        await tester.pumpAndSettle();
        expect(target.hitTestable(), findsOneWidget);
        await tester.tap(target);
      }

      Future<void> logout() async {
        await tap(menu);
        await waitFor(find.text('Cerrar sesión'));
        await tap(find.text('Cerrar sesión'));
        await waitFor(email);
      }

      await app.main();
      await tester.pumpAndSettle();
      if (menu.evaluate().isNotEmpty) await logout();
      await waitFor(email);
      await tap(find.byKey(const Key('openRegister')));
      final name = find.byKey(const Key('name'));
      await waitFor(name);
      if (const bool.fromEnvironment('CAPTURES')) {
        debugPrint('EVENTGO_CAPTURE_registro');
        await tester.pump(const Duration(seconds: 3));
      }
      await tester.enterText(name, 'Sofía Torres');
      await tester.enterText(email, address);
      await tester.enterText(password, secret);
      await tester.enterText(find.byKey(const Key('confirmPassword')), secret);
      await tap(submit);
      await waitFor(find.text('Festival Neón Andino'));
      expect(find.text('¡Hola, Sofía!'), findsOneWidget);
      await logout();
      await tester.enterText(email, address);
      await tester.enterText(password, secret);
      await tap(submit);
      await waitFor(find.text('Festival Neón Andino'));
      expect(find.text('¡Hola, Sofía!'), findsOneWidget);
      await logout();
    },
  );
}
