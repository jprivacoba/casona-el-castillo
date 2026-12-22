import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'theme.dart';

/// Franja de cifras clave bajo la portada. Los datos deben coincidir con el
/// espejo SEO y el FAQ (ver CLAUDE.md).
class StatsStrip extends StatelessWidget {
  const StatsStrip({super.key});

  static const _stats = [
    ('+300', 'invitados en carpa'),
    ('400 m²', 'de carpa'),
    ('+80', 'años de parque francés'),
    ('+300 m²', 'de cocina'),
    ('Privado', 'estacionamiento'),
    ('Civil', 'ceremonia en el lugar'),
  ];

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 700;
    return Container(
      width: double.infinity,
      color: AppTheme.dark,
      padding: EdgeInsets.symmetric(vertical: isMobile ? 24 : 28, horizontal: 16),
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: isMobile ? 12 : 32,
        runSpacing: 20,
        children: [
          for (final (value, label) in _stats)
            SizedBox(
              width: isMobile ? 140 : 160,
              child: Column(
                children: [
                  Text(
                    value,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: AppTheme.goldLight,
                          fontSize: isMobile ? 24 : 30,
                        ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    label.toUpperCase(),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Color(0xFFBBB3AA),
                      fontSize: 10,
                      letterSpacing: 1.5,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Tarjetas por tipo de evento, enlazadas a las landing pages.
class EventTypesSection extends StatelessWidget {
  const EventTypesSection({super.key});

  static const _base = 'https://casonafundoelcastillo.cl';

  static const _events = [
    (
      'Matrimonios',
      'Ceremonia civil, cóctel y fiesta en el mismo parque centenario.',
      'assets/images/carpa/carpa_new1.jpg',
      '$_base/matrimonios-los-andes/',
    ),
    (
      'Eventos corporativos',
      'Carpa equipada, clima controlado y estacionamiento privado.',
      'assets/images/carpa/carpa_new34.jpg',
      '$_base/eventos-corporativos-los-andes/',
    ),
    (
      'Celebraciones',
      'Cumpleaños y fiestas familiares entre árboles centenarios.',
      'assets/images/carpa/carpa_new13.jpg',
      '$_base/centro-de-eventos-los-andes/',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 700;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        vertical: isMobile ? 48 : 72,
        horizontal: isMobile ? 20 : 40,
      ),
      child: Column(
        children: [
          Text(
            'Celebra con nosotros',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 10),
          Container(width: 48, height: 2, color: AppTheme.gold),
          const SizedBox(height: 32),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1200),
            child: LayoutBuilder(
              builder: (context, box) {
                final columns = box.maxWidth < 700 ? 1 : 3;
                final width = (box.maxWidth - 20 * (columns - 1)) / columns;
                return Wrap(
                  spacing: 20,
                  runSpacing: 20,
                  children: [
                    for (final (title, text, image, url) in _events)
                      SizedBox(
                        width: width,
                        child: _EventCard(title: title, text: text, image: image, url: url),
                      ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _EventCard extends StatefulWidget {
  const _EventCard({required this.title, required this.text, required this.image, required this.url});

  final String title;
  final String text;
  final String image;
  final String url;

  @override
  State<_EventCard> createState() => _EventCardState();
}

class _EventCardState extends State<_EventCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      link: true,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          onTap: () => launchUrl(Uri.parse(widget.url), webOnlyWindowName: '_self'),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              height: 380,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  AnimatedScale(
                    scale: _hovered ? 1.06 : 1,
                    duration: const Duration(milliseconds: 400),
                    curve: Curves.easeOut,
                    child: Image.asset(widget.image, fit: BoxFit.cover, cacheWidth: 900),
                  ),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.center,
                        end: Alignment.bottomCenter,
                        colors: [Color(0x00000000), Color(0xEE000000)],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(22),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.title,
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(color: Colors.white, fontSize: 24),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          widget.text,
                          style: const TextStyle(color: Color(0xDDFFFFFF), fontSize: 14, height: 1.5),
                        ),
                        const SizedBox(height: 14),
                        const Text(
                          'VER MÁS →',
                          style: TextStyle(
                            color: AppTheme.goldLight,
                            fontSize: 11,
                            letterSpacing: 2,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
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
