import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../auth/auth_provider.dart';
import '../auth/auth_repository.dart';
import '../core/brand.dart';
import '../core/theme.dart';
import 'events_provider.dart';

class HomeHeader extends StatelessWidget {
  const HomeHeader({
    super.key,
    required this.user,
    required this.search,
    required this.onSearch,
  });
  final User user;
  final TextEditingController search;
  final VoidCallback onSearch;

  @override
  Widget build(BuildContext context) {
    final initials = user.name
        .trim()
        .split(RegExp(r'\s+'))
        .where((s) => s.isNotEmpty)
        .take(2)
        .map((s) => s.characters.first)
        .join()
        .toUpperCase();
    return BrandHeader(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Flexible(child: EventGoLogo(size: 23)),
                PopupMenuButton<String>(
                  tooltip: 'Menú de usuario',
                  position: PopupMenuPosition.under,
                  onSelected: (_) => context.read<AuthProvider>().logout(),
                  itemBuilder: (_) => [
                    PopupMenuItem(
                      enabled: false,
                      child: Text(
                        user.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const PopupMenuDivider(),
                    const PopupMenuItem(
                      value: 'logout',
                      child: Row(
                        children: [
                          Icon(Icons.logout_rounded),
                          SizedBox(width: 10),
                          Flexible(child: Text('Cerrar sesión')),
                        ],
                      ),
                    ),
                  ],
                  child: SizedBox.square(
                    dimension: 48,
                    child: Center(
                      child: CircleAvatar(
                        radius: 20,
                        backgroundColor: InkColors.tint,
                        child: Padding(
                          padding: const EdgeInsets.all(5),
                          child: FittedBox(
                            child: Text(
                              initials,
                              style: titleStyle(16, color: InkColors.dark),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              '¡Hola, ${user.firstName}!',
              style: titleStyle(28, color: Colors.white),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            const Text(
              'Descubre tu próximo evento',
              style: TextStyle(color: Colors.white, fontSize: 15),
            ),
            const SizedBox(height: 18),
            ValueListenableBuilder(
              valueListenable: search,
              builder: (context, value, _) => TextField(
                key: const Key('search'),
                controller: search,
                maxLength: 100,
                onChanged: (_) => onSearch(),
                textInputAction: TextInputAction.search,
                onSubmitted: (value) {
                  final events = context.read<EventsProvider>();
                  events.filter(value, events.categoryId, immediate: true);
                },
                decoration: InputDecoration(
                  counterText: '',
                  hintText: 'Buscar eventos',
                  contentPadding: const EdgeInsets.symmetric(
                    vertical: 14,
                    horizontal: 14,
                  ),
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    color: InkColors.purple,
                    size: 25,
                  ),
                  suffixIcon: value.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Limpiar búsqueda',
                          onPressed: () {
                            search.clear();
                            onSearch();
                          },
                          icon: const Icon(Icons.close_rounded),
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class EventNavigation extends StatelessWidget {
  const EventNavigation({super.key, required this.onTop});
  final VoidCallback onTop;
  static const destinations = [
    ('Inicio', Icons.home_rounded),
    ('Entradas', Icons.confirmation_number_outlined),
    ('Carrito', Icons.shopping_cart_outlined),
    ('Perfil', Icons.person_outline_rounded),
  ];
  @override
  Widget build(BuildContext context) {
    final compact =
        MediaQuery.textScalerOf(context).scale(12) * 6 >
        MediaQuery.sizeOf(context).width / 4;
    final style = Theme.of(context).navigationBarTheme;
    return Material(
      color: style.backgroundColor,
      child: SafeArea(
        top: false,
        child: DecoratedBox(
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: InkColors.outline)),
          ),
          child: Row(
            children: [
              for (final (i, (name, icon)) in destinations.indexed)
                Expanded(
                  child: Semantics(
                    selected: i == 0,
                    button: true,
                    label: compact ? name : null,
                    child: Tooltip(
                      excludeFromSemantics: true,
                      message: name,
                      child: InkWell(
                        onTap: () {
                          if (i == 0) {
                            onTop();
                            return;
                          }
                          ScaffoldMessenger.of(context)
                            ..hideCurrentSnackBar()
                            ..showSnackBar(
                              SnackBar(
                                content: Text(
                                  '$name está pendiente del proyecto final.',
                                ),
                              ),
                            );
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 54,
                                height: 33,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: i == 0 ? style.indicatorColor : null,
                                  borderRadius: BorderRadius.circular(22),
                                ),
                                child: Icon(
                                  icon,
                                  size: 24,
                                  color: i == 0
                                      ? InkColors.purple
                                      : InkColors.muted,
                                ),
                              ),
                              if (!compact) ...[
                                const SizedBox(height: 3),
                                Text(
                                  name,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: i == 0
                                        ? FontWeight.bold
                                        : FontWeight.w500,
                                    color: i == 0
                                        ? InkColors.purple
                                        : InkColors.muted,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
