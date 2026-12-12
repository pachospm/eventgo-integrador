import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../auth/auth_repository.dart';
import '../core/brand.dart';
import '../core/theme.dart';
import 'event_cards.dart';
import 'events_provider.dart';
import 'home_header.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.user});
  final User user;
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final search = TextEditingController();
  final scroll = ScrollController();
  @override
  void dispose() {
    search.dispose();
    scroll.dispose();
    super.dispose();
  }

  void _top() {
    if (MediaQuery.disableAnimationsOf(context)) {
      scroll.jumpTo(0);
      return;
    }
    scroll.animateTo(
      0,
      duration: const Duration(milliseconds: 230),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final events = context.watch<EventsProvider>();
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: darkStatus,
      child: Scaffold(
        bottomNavigationBar: EventNavigation(onTop: _top),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: RefreshIndicator(
              onRefresh: events.refresh,
              child: CustomScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                physics: const AlwaysScrollableScrollPhysics(),
                controller: scroll,
                slivers: [
                  SliverToBoxAdapter(
                    child: HomeHeader(
                      user: widget.user,
                      search: search,
                      onSearch: () =>
                          events.filter(search.text, events.categoryId),
                    ),
                  ),
                  SliverSafeArea(
                    top: false,
                    bottom: false,
                    sliver: SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
                      sliver: SliverMainAxisGroup(
                        slivers: [
                          SliverToBoxAdapter(
                            child: _CatalogHeader(events, search),
                          ),
                          SliverList.separated(
                            itemCount: events.items.length,
                            itemBuilder: (_, i) => EventCard(events.items[i]),
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 12),
                          ),
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.only(top: 12),
                              child: Column(
                                children: [
                                  if (events.listError != null)
                                    _Retry(events.listError!, events.retryList)
                                  else if (events.loadingMore)
                                    const CircularProgressIndicator(
                                      semanticsLabel: 'Cargando más eventos',
                                    )
                                  else if (events.hasMore)
                                    TextButton.icon(
                                      onPressed: events.more,
                                      icon: const Icon(
                                        Icons.expand_more_rounded,
                                      ),
                                      label: const Text('Ver más'),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip(this.label, this.id, this.slug, this.events, this.text);
  final String label, text;
  final String? slug;
  final int? id;
  final EventsProvider events;
  @override
  Widget build(BuildContext context) {
    final selected = events.categoryId == id;
    final color = selected ? Colors.white : InkColors.text;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        selected: selected,
        showCheckmark: false,
        avatar: Icon(
          categoryIcon(slug),
          size: 18,
          color: selected ? Colors.white : InkColors.purple,
        ),
        label: Text(
          label,
          style: TextStyle(
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: color,
          ),
        ),
        onSelected: (_) => events.filter(text, id, immediate: true),
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);
  final String text;
  @override
  Widget build(BuildContext context) =>
      Semantics(header: true, child: Text(text, style: titleStyle(21)));
}

class _Placeholder extends StatelessWidget {
  const _Placeholder(this.height);
  final double height;
  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Cargando',
    child: Container(
      height: height,
      decoration: BoxDecoration(
        color: InkColors.outline,
        borderRadius: BorderRadius.circular(20),
      ),
    ),
  );
}

class _Retry extends StatelessWidget {
  const _Retry(this.message, this.action);
  final String message;
  final VoidCallback action;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 16),
    child: Column(
      children: [
        Semantics(
          liveRegion: true,
          child: Text(message, textAlign: TextAlign.center),
        ),
        TextButton.icon(
          onPressed: action,
          icon: const Icon(Icons.refresh),
          label: const Text('Reintentar'),
        ),
      ],
    ),
  );
}

class _CatalogHeader extends StatelessWidget {
  const _CatalogHeader(this.events, this.search);
  final EventsProvider events;
  final TextEditingController search;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const _Heading('Categorías'),
      const SizedBox(height: 8),
      if (events.loadingCategories && events.categories.isEmpty)
        const _Placeholder(48)
      else
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _Chip('Todos', null, null, events, search.text),
              for (final c in events.categories)
                _Chip(c.name, c.id, c.slug, events, search.text),
            ],
          ),
        ),
      if (events.categoryError != null)
        _Retry(events.categoryError!, events.refresh),
      if (!events.filtered) ...[
        if (events.loadingFeatured || events.featured.isNotEmpty) ...[
          const SizedBox(height: 20),
          const _Heading('Eventos destacados'),
          const SizedBox(height: 14),
          if (events.featured.isEmpty)
            const _Placeholder(204)
          else
            FeaturedCarousel(
              events.featured,
              key: ValueKey(events.featured.map((e) => e.id).join(',')),
            ),
        ],
        if (events.featuredError != null)
          _Retry(events.featuredError!, events.refresh),
      ],
      const SizedBox(height: 24),
      _Heading(events.filtered ? 'Resultados' : 'Próximos eventos'),
      const SizedBox(height: 14),
      if (events.loading && events.items.isEmpty) ...[
        const _Placeholder(126),
        const SizedBox(height: 12),
        const _Placeholder(126),
      ] else if (events.items.isEmpty && events.listError == null)
        Column(
          children: [
            const SizedBox(height: 24),
            const Icon(
              Icons.search_off_rounded,
              size: 44,
              color: InkColors.muted,
            ),
            const SizedBox(height: 12),
            Text(
              'No encontramos eventos',
              style: titleStyle(18),
              textAlign: TextAlign.center,
            ),
            TextButton(
              onPressed: () {
                search.clear();
                events.filter('', null, immediate: true);
              },
              child: Text(events.filtered ? 'Limpiar filtros' : 'Actualizar'),
            ),
          ],
        ),
    ],
  );
}
