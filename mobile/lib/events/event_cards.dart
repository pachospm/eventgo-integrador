import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme.dart';
import 'models.dart';

IconData categoryIcon(String? slug) => switch (slug) {
  null => Icons.grid_view_rounded,
  'musica' => Icons.music_note_rounded,
  'tecnologia' => Icons.devices_rounded,
  'deportes' => Icons.sports_soccer_rounded,
  'cultura' => Icons.theater_comedy_outlined,
  'gastronomia' => Icons.restaurant_rounded,
  'conferencias' => Icons.mic_none_rounded,
  _ => Icons.local_activity_outlined,
};

class EventImage extends StatelessWidget {
  const EventImage(this.event, {super.key, this.small = false});
  final Event event;
  final bool small;
  static const covers = {
    'neon',
    'orbit',
    'film',
    'race',
    'coffee',
    'talk',
    'jazz',
    'bike',
    'robot',
    'art',
    'flavors',
    'city',
  };
  @override
  Widget build(BuildContext context) {
    final key = event.imageKey;
    final uri = Uri.tryParse(event.imageUrl ?? '');
    final width = small ? 350 : 1080;
    Widget fallback() => ColoredBox(
      color: InkColors.tint,
      child: Center(
        child: Icon(
          categoryIcon(event.category.slug),
          color: InkColors.purple,
          size: 38,
        ),
      ),
    );
    if (covers.contains(key)) {
      return Image.asset(
        'assets/events/$key.jpg',
        fit: BoxFit.cover,
        cacheWidth: width,
        excludeFromSemantics: true,
        errorBuilder: (_, _, _) => fallback(),
      );
    }
    if (uri != null &&
        uri.scheme == 'https' &&
        uri.host.isNotEmpty &&
        uri.userInfo.isEmpty) {
      return Image.network(
        uri.toString(),
        cacheWidth: width,
        fit: BoxFit.cover,
        excludeFromSemantics: true,
        frameBuilder: (_, child, frame, _) =>
            frame == null ? fallback() : child,
        errorBuilder: (_, _, _) => fallback(),
      );
    }
    return fallback();
  }
}

class EventCard extends StatelessWidget {
  const EventCard(this.event, {super.key});
  final Event event;
  @override
  Widget build(BuildContext context) {
    final large = MediaQuery.textScalerOf(context).scale(16) > 22;
    final photo = ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: SizedBox(
        width: large ? double.infinity : 88,
        height: large ? 144 : 105,
        child: EventImage(event, small: !large),
      ),
    );
    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${event.date}  ·  ${event.category.name}',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: InkColors.purple,
            fontWeight: FontWeight.w600,
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          event.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: titleStyle(17),
        ),
        const SizedBox(height: 5),
        Text(
          [event.venue, event.city].where((s) => s.isNotEmpty).join(', '),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 6),
        Text(
          event.price,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 15,
            color: event.priceCop == 0 ? InkColors.green : InkColors.dark,
          ),
        ),
      ],
    );
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: large
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [photo, const SizedBox(height: 12), details],
              )
            : Row(
                children: [
                  photo,
                  const SizedBox(width: 13),
                  Expanded(child: details),
                ],
              ),
      ),
    );
  }
}

class FeaturedCarousel extends StatefulWidget {
  const FeaturedCarousel(this.events, {super.key});
  final List<Event> events;
  @override
  State<FeaturedCarousel> createState() => _FeaturedCarouselState();
}

class _FeaturedCarouselState extends State<FeaturedCarousel> {
  final controller = PageController(keepPage: false);
  int index = 0;
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
    return Column(
      children: [
        LayoutBuilder(
          builder: (context, box) {
            final height = math.max(box.maxWidth * 9 / 16, 42 + 162 * scale);
            return SizedBox(
              height: height,
              child: PageView.builder(
                controller: controller,
                itemCount: widget.events.length,
                onPageChanged: (v) => setState(() => index = v),
                itemBuilder: (_, i) => _FeaturedCard(widget.events[i]),
              ),
            );
          },
        ),
        if (widget.events.length > 1)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Semantics(
              label: 'Evento ${index + 1} de ${widget.events.length}',
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (int i = 0; i < widget.events.length; i++)
                    AnimatedContainer(
                      duration: MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : const Duration(milliseconds: 180),
                      height: 7,
                      width: index == i ? 22 : 7,
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      decoration: BoxDecoration(
                        color: index == i
                            ? InkColors.purple
                            : InkColors.outline,
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _FeaturedCard extends StatelessWidget {
  const _FeaturedCard(this.event);
  final Event event;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 2),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: Stack(
        fit: StackFit.expand,
        children: [
          EventImage(event),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: [0, .3, .72, 1],
                colors: [
                  Color(0x550d0921),
                  Color(0x150d0921),
                  Color(0xb80d0921),
                  Color(0xfa0d0921),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: InkColors.mint,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.star_rounded,
                          size: 16,
                          color: InkColors.text,
                        ),
                        SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            'Destacado',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const Spacer(),
                Text(
                  event.date,
                  style: const TextStyle(
                    color: InkColors.mint,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  event.title,
                  style: titleStyle(22, color: Colors.white),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(
                      Icons.location_on_outlined,
                      color: Colors.white,
                      size: 17,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        event.city.isEmpty ? event.venue : event.city,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        event.price,
                        textAlign: TextAlign.end,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
