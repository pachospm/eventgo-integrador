import '../core/api.dart';
import 'models.dart';

abstract interface class EventsRepository {
  Future<List<Category>> categories();
  Future<EventPage> events({
    int page = 1,
    String search = '',
    int? categoryId,
    bool featured = false,
  });
}

class ApiEventsRepository implements EventsRepository {
  ApiEventsRepository(this.api, this.token);
  final ApiClient api;
  final String token;
  @override
  Future<List<Category>> categories() => api.request(
    'categories',
    (data) => (data as List).map(Category.fromJson).toList(),
    token: token,
  );

  @override
  Future<EventPage> events({
    int page = 1,
    String search = '',
    int? categoryId,
    bool featured = false,
  }) => api.request(
    'events',
    EventPage.fromJson,
    token: token,
    query: {
      'page': '$page',
      'limit': featured ? '5' : '6',
      if (search.isNotEmpty) 'search': search,
      if (categoryId != null) 'categoryId': '$categoryId',
      if (featured) 'featured': 'true',
    },
  );
}
