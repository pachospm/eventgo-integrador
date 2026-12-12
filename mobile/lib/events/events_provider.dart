import 'dart:async';

import 'package:flutter/foundation.dart' hide Category;

import '../core/api.dart';
import 'events_repository.dart';
import 'models.dart';

class EventsProvider extends ChangeNotifier {
  EventsProvider(this.repository, this.onExpired);
  final EventsRepository repository;
  final VoidCallback onExpired;
  List<Category> categories = [];
  List<Event> featured = [], items = [];
  String search = '';
  int? categoryId;
  String? listError, featuredError, categoryError;
  bool loading = false,
      loadingMore = false,
      loadingFeatured = false,
      loadingCategories = false;
  int _page = 0, _pages = 0, _listRequest = 0, _headerRequest = 0;
  bool _disposed = false;
  bool _retryPage = false;
  Timer? _debounce;
  bool get filtered => categoryId != null || search.isNotEmpty;
  bool get hasMore => _page < _pages;

  Future<void> refresh() async {
    _debounce?.cancel();
    final id = ++_headerRequest;
    await Future.wait([_load(), _loadCategories(id), _loadHighlights(id)]);
  }

  void _error(ApiFailure e, ValueChanged<String> setMessage) {
    if (e == ApiFailure.expired) {
      onExpired();
    } else {
      setMessage(e.message);
    }
  }

  Future<void> _loadCategories(int id) async {
    loadingCategories = true;
    categoryError = null;
    notifyListeners();
    bool active() => !_disposed && id == _headerRequest;
    try {
      final data = await repository.categories();
      if (active()) categories = data;
    } on ApiFailure catch (e) {
      if (active()) _error(e, (message) => categoryError = message);
    } finally {
      if (active()) {
        loadingCategories = false;
        notifyListeners();
      }
    }
  }

  Future<void> _loadHighlights(int id) async {
    loadingFeatured = true;
    featuredError = null;
    notifyListeners();
    bool active() => !_disposed && id == _headerRequest;
    try {
      final result = await repository.events(featured: true);
      if (active()) featured = result.items;
    } on ApiFailure catch (e) {
      if (active()) _error(e, (message) => featuredError = message);
    } finally {
      if (active()) {
        loadingFeatured = false;
        notifyListeners();
      }
    }
  }

  void filter(String text, int? category, {bool immediate = false}) {
    final next = text.trim();
    if (next == search && category == categoryId && !immediate) return;
    _debounce?.cancel();
    // Invalidar la petición anterior incluso durante la espera del buscador.
    _listRequest++;
    search = next;
    categoryId = category;
    items = [];
    _page = _pages = 0;
    listError = null;
    loading = true;
    loadingMore = false;
    notifyListeners();
    if (immediate || next.isEmpty) {
      unawaited(_load());
    } else {
      _debounce = Timer(const Duration(milliseconds: 350), _load);
    }
  }

  Future<void> retryList() => _retryPage ? more() : _load();

  Future<void> more() async {
    if (!loading && !loadingMore && hasMore) await _load(append: true);
  }

  Future<void> _load({bool append = false}) async {
    final id = ++_listRequest;
    bool active() => !_disposed && id == _listRequest;
    _retryPage = append;
    loading = !append;
    loadingMore = append;
    listError = null;
    notifyListeners();
    try {
      final result = await repository.events(
        page: append ? _page + 1 : 1,
        search: search,
        categoryId: categoryId,
      );
      if (!active()) return;
      final seen = <int>{};
      items = [
        if (append) ...items,
        ...result.items,
      ].where((item) => seen.add(item.id)).toList();
      _page = result.page;
      _pages = result.pages;
    } on ApiFailure catch (e) {
      if (active()) _error(e, (message) => listError = message);
    } finally {
      if (active()) {
        loading = false;
        loadingMore = false;
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _debounce?.cancel();
    super.dispose();
  }
}
