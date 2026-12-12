import 'package:eventgo/app.dart';
import 'package:eventgo/core/api.dart';
import 'package:eventgo/events/event_cards.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'fakes.dart';

void main() {
  setUpAll(() => initializeDateFormatting('es_CO'));
  late FakeAuth auth;
  late FakeEvents events;
  late MemoryStore store;
  setUp(() {
    auth = FakeAuth();
    events = FakeEvents();
    store = MemoryStore();
  });

  final email = find.byKey(const Key('email'));
  final password = find.byKey(const Key('password'));
  final submit = find.byKey(const Key('submit'));
  final search = find.byKey(const Key('search'));

  Future<void> launch(
    WidgetTester tester, {
    double width = 390,
    double scale = 1,
    double height = 844,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = Size(width, height);
    tester.platformDispatcher.textScaleFactorTestValue = scale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      EventGo(auth: auth, store: store, events: (_) => events),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder target) async {
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  testWidgets(
    'valida, diferencia errores, mantiene el correo y cierra sesión',
    (tester) async {
      await launch(tester);
      await tap(tester, submit);
      expect(find.text('Ingresa un correo válido.'), findsOneWidget);
      expect(auth.calls, 0);
      await tester.enterText(email, 'prueba@example.test');
      await tester.enterText(password, 'prueba');
      await tap(tester, find.byTooltip('Mostrar contraseña'));
      expect(find.byTooltip('Ocultar contraseña'), findsOneWidget);
      for (final error in [ApiFailure.credentials, ApiFailure.network]) {
        auth.error = error;
        await tap(tester, submit);
        expect(find.text(error.message), findsOneWidget);
        expect(find.text('prueba@example.test'), findsOneWidget);
      }
      auth.error = null;
      await tap(tester, submit);
      expect(find.text('¡Hola, Valentina!'), findsOneWidget);
      await tap(tester, find.text('Carrito'));
      expect(
        find.textContaining('pendiente del proyecto final'),
        findsOneWidget,
      );
      await tap(tester, find.byTooltip('Menú de usuario'));
      await tap(tester, find.text('Cerrar sesión'));
      expect(email, findsOneWidget);
      expect(store.token, isNull);
      expect(find.byType(EventCard), findsNothing);
    },
  );

  testWidgets(
    'restauración sin red, reintento, búsqueda vacía, limpiar y paginar',
    (tester) async {
      store.token = 'demo';
      auth.error = ApiFailure.network;
      await launch(tester);
      auth.error = null;
      await tap(tester, find.text('Reintentar'));
      expect(find.byType(FeaturedCarousel), findsOneWidget);
      await tester.enterText(search, 'zzz');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(find.text('No encontramos eventos'), findsOneWidget);
      expect(find.byType(FeaturedCarousel), findsNothing);
      await tap(tester, find.text('Limpiar filtros'));
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -600));
      await tester.pumpAndSettle();
      await tap(tester, find.text('Ver más'));
      expect(find.text('Ver más'), findsNothing);
      expect(find.byIcon(Icons.music_note_rounded), findsWidgets);
    },
  );

  for (final width in [320.0, 360.0, 390.0, 430.0, 800.0]) {
    for (final scale in [1.0, 1.3, 2.0]) {
      testWidgets('Login y Home a $width dp con texto $scale y teclado', (
        tester,
      ) async {
        await launch(
          tester,
          width: width,
          scale: scale,
          height: width == 800 ? 420 : 650,
        );
        await tester.enterText(email, 'prueba@example.test');
        tester.view.viewInsets = const FakeViewPadding(bottom: 260);
        await tester.enterText(password, 'prueba');
        await tester.pumpAndSettle();
        await tester.ensureVisible(submit);
        tester.view.resetViewInsets();
        await tester.pumpAndSettle();
        await tap(tester, submit);
        expect(search, findsOneWidget);
        if (find.byType(FeaturedCarousel).evaluate().isEmpty) {
          await tester.drag(
            find.byType(CustomScrollView),
            const Offset(0, -250),
          );
          await tester.pumpAndSettle();
        }
        expect(find.byType(FeaturedCarousel), findsOneWidget);
        await tester.drag(find.byType(CustomScrollView), const Offset(0, -520));
        await tester.pumpAndSettle();
        expect(find.byType(CustomScrollView), findsOneWidget);
      });
    }
  }
}
