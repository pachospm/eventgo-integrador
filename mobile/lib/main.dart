import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:intl/date_symbol_data_local.dart';

import 'app.dart';
import 'auth/auth_repository.dart';
import 'core/api.dart';
import 'events/events_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('es_CO');
  final api = ApiClient(apiBaseUrl, http.Client());
  runApp(
    EventGo(
      auth: ApiAuthRepository(api),
      store: SecureTokenStore(),
      events: (token) => ApiEventsRepository(api, token),
      onClose: api.close,
    ),
  );
}
