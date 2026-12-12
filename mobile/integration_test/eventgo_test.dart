import 'package:eventgo/main.dart' as app;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('Login, catálogo, restauración y salida reales', (tester) async {
    const demoEmail = String.fromEnvironment('DEMO_EMAIL');
    const demoPassword = String.fromEnvironment('DEMO_PASSWORD');
    if (demoEmail.isEmpty || demoPassword.isEmpty) {
      fail('Usa node scripts/test-mobile.cjs desde la raíz del proyecto.');
    }
    final email = find.byKey(const Key('email'));
    final menu = find.byTooltip('Menú de usuario');
    Future<void> waitFor(Finder target) async {
      for (var i = 0; i < 100 && target.evaluate().isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 150));
      }
      expect(target, findsWidgets);
      await tester.pumpAndSettle();
    }

    Future<void> capture(String name) async {
      if (const bool.fromEnvironment('CAPTURES')) {
        await tester.pump(const Duration(milliseconds: 600));
        debugPrint('EVENTGO_CAPTURE_$name');
        await tester.pump(const Duration(seconds: 3));
      }
    }

    Future<void> logout() async {
      await tester.tap(menu);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cerrar sesión'));
      await waitFor(email);
    }

    await app.main();
    await tester.pumpAndSettle();
    if (menu.evaluate().isNotEmpty) await logout();
    await waitFor(email);
    await capture('login');
    await tester.enterText(email, demoEmail);
    await tester.enterText(find.byKey(const Key('password')), demoPassword);
    final submit = find.byKey(const Key('submit'));
    // El teclado de iOS anima los márgenes después de editar el campo.
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    await tester.ensureVisible(submit);
    await tester.pumpAndSettle();
    expect(submit.hitTestable(), findsOneWidget);
    await tester.tap(submit);
    await waitFor(find.text('Festival Neón Andino'));
    expect(find.text('¡Hola, Valentina!'), findsOneWidget);
    await capture('home');
    await tester.tap(find.text('Música'));
    await waitFor(find.text('Jazz junto al río'));
    await tester.enterText(find.byKey(const Key('search')), 'jazz');
    await tester.pump(const Duration(milliseconds: 450));
    await waitFor(find.text('Jazz junto al río'));
    expect(find.text('Festival Neón Andino'), findsNothing);

    // Desmontar la app por completo, reabrir con Keychain y validar /auth/me.
    await tester.pumpWidget(const SizedBox.shrink());
    await app.main();
    await waitFor(find.text('Eventos destacados'));
    expect(find.text('¡Hola, Valentina!'), findsOneWidget);
    await logout();
  });
}
