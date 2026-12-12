import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'auth/auth_provider.dart';
import 'auth/auth_repository.dart';
import 'auth/login_screen.dart';
import 'core/theme.dart';
import 'events/events_provider.dart';
import 'events/events_repository.dart';
import 'events/home_screen.dart';

class EventGo extends StatefulWidget {
  const EventGo({
    super.key,
    required this.auth,
    required this.store,
    required this.events,
    this.onClose,
  });
  final AuthRepository auth;
  final TokenStore store;
  final EventsRepository Function(String token) events;
  final VoidCallback? onClose;

  @override
  State<EventGo> createState() => _EventGoState();
}

class _EventGoState extends State<EventGo> {
  late final auth = AuthProvider(widget.auth, widget.store)..restore();
  late final router = GoRouter(
    refreshListenable: auth,
    redirect: (context, state) {
      final destination = switch (auth.state) {
        AuthState.authenticated => '/inicio',
        AuthState.signedOut || AuthState.authenticating =>
          state.uri.path == '/login/registro' ? '/login/registro' : '/login',
        _ => '/',
      };
      return state.uri.path == destination ? null : destination;
    },
    routes: [
      GoRoute(path: '/', builder: (_, _) => const SessionGate()),
      GoRoute(
        path: '/login',
        builder: (_, _) => const LoginScreen(),
        routes: [
          GoRoute(
            path: 'registro',
            builder: (_, _) => const LoginScreen(registering: true),
          ),
        ],
      ),
      GoRoute(
        path: '/inicio',
        builder: (_, _) {
          final session = auth.session;
          if (session == null) return const SessionGate();
          // El catálogo vive exactamente lo que vive la ruta de esta sesión.
          return ChangeNotifierProvider(
            key: ObjectKey(session),
            create: (_) => EventsProvider(
              widget.events(session.token),
              () => auth.expire(session),
            )..refresh(),
            child: HomeScreen(user: session.user),
          );
        },
      ),
    ],
  );

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider.value(
    value: auth,
    child: MaterialApp.router(
      debugShowCheckedModeBanner: false,
      title: 'EventGo',
      theme: eventTheme,
      locale: const Locale('es', 'CO'),
      supportedLocales: const [Locale('es', 'CO')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      routerConfig: router,
    ),
  );

  @override
  void dispose() {
    router.dispose();
    auth.dispose();
    widget.onClose?.call();
    super.dispose();
  }
}
