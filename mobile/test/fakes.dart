import 'package:eventgo/auth/auth_repository.dart';
import 'package:eventgo/core/api.dart';
import 'package:eventgo/events/events_repository.dart';
import 'package:eventgo/events/models.dart';

const user = User(3, 'Valentina Ríos', 'valentina@eventgo.local');

class MemoryStore implements TokenStore {
  String? token;
  bool fail = false;
  @override
  Future<String?> read() async => token;
  @override
  Future<void> clear() async {
    if (fail) throw Exception();
    token = null;
  }

  @override
  Future<void> write(String value) async {
    if (fail) throw Exception();
    token = value;
  }
}

class FakeAuth implements AuthRepository {
  ApiFailure? error;
  int calls = 0;
  int registrations = 0;
  @override
  Future<Session> register(String name, String email, String password) async {
    registrations++;
    if (error != null) throw error!;
    return Session('new-$registrations', User(4, name, email));
  }

  @override
  Future<Session> login(String email, String password) async {
    calls++;
    if (error != null) throw error!;
    return Session('demo-$calls', user);
  }

  @override
  Future<User> me(String token) async {
    if (error != null) throw error!;
    return user;
  }
}

Event event(int id, {int price = 85000}) => Event.fromJson({
  'id': id,
  'title': 'Festival Neón Andino de música y cultura $id',
  'description': 'Descripción',
  'startsAt': '2027-01-01T00:10:00.000Z',
  'location': 'Parque Simón Bolívar',
  'city': 'Bogotá',
  'priceCop': price,
  'currency': 'COP',
  'imageKey': '../inexistente',
  'featured': true,
  'category': {'id': 1, 'name': 'Música', 'slug': 'musica'},
});

class FakeEvents implements EventsRepository {
  ApiFailure? error;
  int requests = 0;
  @override
  Future<List<Category>> categories() async => [
    const Category(1, 'Música', 'musica'),
    const Category(2, 'Cultura', 'cultura'),
  ];
  @override
  Future<EventPage> events({
    int page = 1,
    String search = '',
    int? categoryId,
    bool featured = false,
  }) async {
    requests++;
    if (featured) return EventPage([event(1), event(2)], 1, 1);
    if (error != null) throw error!;
    if (search != '') return const EventPage([], 1, 0);
    return EventPage([event(page), event(page + 1)], page, 2);
  }
}
