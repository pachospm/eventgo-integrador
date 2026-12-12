import 'package:intl/intl.dart';

import '../core/api.dart';

class Category {
  const Category(this.id, this.name, this.slug);
  final int id;
  final String name, slug;
  factory Category.fromJson(Object? data) {
    final json = data as Json;
    return Category(
      json['id'] as int,
      json['name'] as String,
      json['slug'] as String,
    );
  }
}

class Event {
  Event.fromJson(Object? data) : this._(data as Json);
  Event._(Json json)
    : id = json['id'] as int,
      title = json['title'] as String,
      description = json['description'] as String,
      venue = json['location'] as String,
      city = json['city'] as String,
      startsAt = DateTime.parse(json['startsAt'] as String).toUtc(),
      priceCop = json['priceCop'] as int,
      featured = json['featured'] as bool,
      imageKey = json['imageKey'] as String?,
      imageUrl = json['imageUrl'] as String?,
      category = Category.fromJson(json['category']) {
    if (json['currency'] != 'COP' || priceCop < 0) {
      throw const FormatException('Precio inválido');
    }
  }
  final int id, priceCop;
  final String title, description, venue, city;
  final String? imageKey, imageUrl;
  final DateTime startsAt;
  final Category category;
  final bool featured;

  // Bogotá usa UTC-5 todo el año, independientemente de la zona del teléfono.
  DateTime get bogota => startsAt.subtract(const Duration(hours: 5));
  String get date =>
      DateFormat('d MMM · HH:mm', 'es_CO').format(bogota).replaceAll('.', '');
  String get price => priceCop == 0
      ? 'Gratis'
      : r'$' + NumberFormat.decimalPattern('es_CO').format(priceCop);
}

class EventPage {
  const EventPage(this.items, this.page, this.pages);
  final List<Event> items;
  final int page, pages;
  factory EventPage.fromJson(Object? data) {
    final json = data as Json;
    final meta = json['meta'] as Json;
    return EventPage(
      (json['data'] as List).map(Event.fromJson).toList(),
      meta['page'] as int,
      meta['totalPages'] as int,
    );
  }
}
