import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:video_player/video_player.dart';
import 'analytics.dart';
import 'config.dart';
import 'theme.dart';
import 'home_screen.dart';
import 'highlights_section.dart';
import 'gallery_screen.dart';
import 'menu_screen.dart';
import 'contact_screen.dart';
import 'faq_section.dart';
import 'sections.dart';


// Se captura antes de runApp() porque el Router interno de MaterialApp
// reescribe el hash de la URL (a "#/") apenas se construye el árbol de
// widgets — si se lee Uri.base.fragment después, ya se perdió.
String? _initialFragment;

void main() {
  _initialFragment = Uri.base.fragment.isEmpty ? null : Uri.base.fragment;
  runApp(const CasonaApp());
}

class CasonaApp extends StatelessWidget {
  const CasonaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Casona Fundo El Castillo',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      // El mouse queda fuera del arrastre a propósito: con él, click y
      // arrastrar movía la página en vez de seleccionar texto. Los visores de
      // fotos lo reactivan localmente (ver ScrollConfiguration en ellos).
      scrollBehavior: const MaterialScrollBehavior().copyWith(
        dragDevices: {
          PointerDeviceKind.touch,
          PointerDeviceKind.trackpad,
        },
      ),
      home: const MainNavigation(),
    );
  }
}

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  final ScrollController _scrollController = ScrollController();

  final GlobalKey _homeKey = GlobalKey();
  final GlobalKey _aboutKey = GlobalKey();
  final GlobalKey _historiaEventosKey = GlobalKey();
  final GlobalKey _galleryKey = GlobalKey();
  final GlobalKey _menuKey = GlobalKey();
  final GlobalKey _locationKey = GlobalKey();
  final GlobalKey _faqKey = GlobalKey();
  final GlobalKey _contactKey = GlobalKey();

  void _scrollToSection(GlobalKey key) {
    final ctx = key.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 700),
        curve: Curves.easeInOut,
      );
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToFragment());
  }

  void _scrollToFragment() {
    final key = switch (_initialFragment) {
      'inicio' => _homeKey,
      'nosotros' => _aboutKey,
      'galeria' => _galleryKey,
      'historia' => _historiaEventosKey,
      'ubicacion' => _locationKey,
      'menu' => _menuKey,
      'faq' => _faqKey,
      'contacto' => _contactKey,
      _ => null,
    };
    if (key != null) _scrollToSection(key);
  }

  void _showVideoModal() {
    showDialog(
      context: context,
      barrierColor: Colors.black87,
      builder: (_) => const _VideoModal(),
    );
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // El menú completo más el botón "Cotizar" necesita ~1180px; bajo eso, drawer.
    final compactNav = MediaQuery.of(context).size.width < 1180;

    return Scaffold(
      backgroundColor: AppTheme.cream,
      drawer: compactNav ? _buildDrawer(context) : null,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(64),
        child: Builder(
          builder: (ctx) => Container(
            decoration: const BoxDecoration(
              color: AppTheme.cream,
              border: Border(
                bottom: BorderSide(color: Color(0xFFE8DDD0), width: 1),
              ),
            ),
            child: SafeArea(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: compactNav ? 16 : 32),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () => _scrollToSection(_homeKey),
                      child: Image.asset(
                        'assets/images/logo.png',
                        height: 48,
                      ),
                    ),
                    const Spacer(),
                    if (compactNav) ...[
                      _quoteButton(),
                      const SizedBox(width: 8),
                      IconButton(
                        icon: const Icon(Icons.menu, color: AppTheme.dark),
                        onPressed: () => Scaffold.of(ctx).openDrawer(),
                      ),
                    ] else ...[
                      _navItem('Inicio', _homeKey),
                      _navItem('Quiénes Somos', _aboutKey),
                      _navItem('Galería', _galleryKey),
                      _navItem('Historia y Eventos', _historiaEventosKey),
                      _navItem('Ubicación', _locationKey),
                      if (AppConfig.showMenu) _navItem('Menú', _menuKey),
                      _navItem('FAQ', _faqKey),
                      _navItem('Contacto', _contactKey),
                      const SizedBox(width: 8),
                      _SocialIcon(
                        faIcon: FontAwesomeIcons.instagram,
                        url: 'https://www.instagram.com/casonafundoelcastillo/',
                        dark: false,
                      ),
                      const SizedBox(width: 8),
                      _SocialIcon(
                        faIcon: FontAwesomeIcons.whatsapp,
                        url: 'https://wa.me/56997794301',
                        dark: false,
                      ),
                      const SizedBox(width: 16),
                      _quoteButton(),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Escríbenos por WhatsApp',
        backgroundColor: const Color(0xFF25D366),
        foregroundColor: Colors.white,
        shape: const CircleBorder(),
        onPressed: () {
          trackEvent('contact_click', {'channel': 'whatsapp'});
          launchUrl(Uri.parse('https://wa.me/56997794301'), mode: LaunchMode.externalApplication);
        },
        child: const FaIcon(FontAwesomeIcons.whatsapp, size: 28),
      ),
      body: SelectionArea(
        child: SingleChildScrollView(
          controller: _scrollController,
          physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
          child: Column(
            children: [
              HomeScreen(
                key: _homeKey,
                onContactTap: () => _scrollToSection(_contactKey),
                onVideoTap: _showVideoModal,
              ),
              const StatsStrip(),
              const EventTypesSection(),
              AboutSection(key: _aboutKey),
              GallerySection(key: _galleryKey),
              HistoriaEventosSection(key: _historiaEventosKey),
              LocationSection(key: _locationKey),
              if (AppConfig.showMenu) MenuScreen(key: _menuKey),
              FaqSection(key: _faqKey),
              ContactSection(key: _contactKey),
              _buildFooter(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _quoteButton() {
    return FilledButton(
      onPressed: () => _scrollToSection(_contactKey),
      style: FilledButton.styleFrom(
        backgroundColor: AppTheme.gold,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
      ),
      child: const Text(
        'COTIZAR',
        style: TextStyle(fontSize: 12, letterSpacing: 1.5, fontWeight: FontWeight.w700),
      ),
    );
  }

  Widget _buildDrawer(BuildContext context) {
    return Drawer(
      backgroundColor: AppTheme.cream,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
              child: Image.asset('assets/images/logo.png', height: 56),
            ),
            const Divider(color: Color(0xFFE8DDD0), height: 1),
            const SizedBox(height: 8),
            _drawerItem(context, 'Inicio', _homeKey),
            _drawerItem(context, 'Quiénes Somos', _aboutKey),
            _drawerItem(context, 'Galería', _galleryKey),
            _drawerItem(context, 'Historia y Eventos', _historiaEventosKey),
            _drawerItem(context, 'Ubicación', _locationKey),
            if (AppConfig.showMenu) _drawerItem(context, 'Menú', _menuKey),
            _drawerItem(context, 'Preguntas Frecuentes', _faqKey),
            _drawerItem(context, 'Contacto', _contactKey),
            const SizedBox(height: 16),
            const Divider(color: Color(0xFFE8DDD0), height: 1),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Row(
                children: [
                  _SocialIcon(
                    faIcon: FontAwesomeIcons.instagram,
                    url: 'https://www.instagram.com/casonafundoelcastillo/',
                    dark: false,
                  ),
                  const SizedBox(width: 12),
                  _SocialIcon(
                    faIcon: FontAwesomeIcons.whatsapp,
                    url: 'https://wa.me/56997794301',
                    dark: false,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _drawerItem(BuildContext context, String title, GlobalKey key) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 2),
      title: Text(
        title,
        style: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w500,
          color: AppTheme.text,
          letterSpacing: 0.3,
        ),
      ),
      onTap: () {
        Navigator.pop(context);
        Future.delayed(
          const Duration(milliseconds: 300),
          () => _scrollToSection(key),
        );
      },
    );
  }

  Widget _navItem(String title, GlobalKey key) {
    return TextButton(
      onPressed: () => _scrollToSection(key),
      style: TextButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        foregroundColor: AppTheme.text,
      ),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          letterSpacing: 0.3,
        ),
      ),
    );
  }

  Widget _buildFooter() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 32),
      width: double.infinity,
      color: AppTheme.dark,
      child: Column(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.asset(
              'assets/images/logo.png',
              height: 100,
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'Calle Larga, Los Andes · Valparaíso, Chile',
            textAlign: TextAlign.center,
            style: TextStyle(color: Color(0xFFBBB3AA), fontSize: 14),
          ),
          const SizedBox(height: 4),
          const Text(
            'casonaelcastillo1933@gmail.com',
            textAlign: TextAlign.center,
            style: TextStyle(color: Color(0xFFBBB3AA), fontSize: 14),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _SocialIcon(
                faIcon: FontAwesomeIcons.instagram,
                url: 'https://www.instagram.com/casonafundoelcastillo/',
              ),
              const SizedBox(width: 12),
              _SocialIcon(
                faIcon: FontAwesomeIcons.whatsapp,
                url: 'https://wa.me/56997794301',
              ),
            ],
          ),
          const SizedBox(height: 28),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 16,
            runSpacing: 8,
            children: [
              _footerLink('Matrimonios en Los Andes', 'https://casonafundoelcastillo.cl/matrimonios-los-andes/'),
              _footerLink('Centro de eventos en Los Andes', 'https://casonafundoelcastillo.cl/centro-de-eventos-los-andes/'),
              _footerLink('Eventos corporativos en Los Andes', 'https://casonafundoelcastillo.cl/eventos-corporativos-los-andes/'),
            ],
          ),
          const SizedBox(height: 20),
          const Text(
            '© 2026 Casona Fundo El Castillo · Todos los derechos reservados',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11, color: Color(0xFF6A6058)),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                'Hecho con ❤️ por ',
                style: TextStyle(fontSize: 11, color: Color(0xFF6A6058)),
              ),
              GestureDetector(
                onTap: () => launchUrl(Uri.parse('https://www.mapcloud.cl'), mode: LaunchMode.externalApplication),
                child: const Text(
                  'MapCloud',
                  style: TextStyle(fontSize: 11, color: Color(0xFFBBB3AA), decoration: TextDecoration.underline),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _footerLink(String label, String url) {
    return GestureDetector(
      onTap: () => launchUrl(Uri.parse(url), webOnlyWindowName: '_self'),
      child: Text(
        label,
        style: const TextStyle(fontSize: 12, color: Color(0xFFBBB3AA), decoration: TextDecoration.underline),
      ),
    );
  }
}

class _SocialIcon extends StatefulWidget {
  final FaIconData faIcon;
  final String url;
  final bool dark; // true = footer (dark bg), false = navbar (light bg)
  const _SocialIcon({required this.faIcon, required this.url, this.dark = true});

  @override
  State<_SocialIcon> createState() => _SocialIconState();
}

class _SocialIconState extends State<_SocialIcon> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final idleColor = widget.dark ? const Color(0xFFBBB3AA) : AppTheme.muted;
    final idleBorder = widget.dark ? const Color(0xFF4A4038) : const Color(0xFFD0C8BC);
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: () {
          trackEvent('contact_click', {
            'channel': widget.url.contains('wa.me') ? 'whatsapp' : 'instagram',
          });
          launchUrl(Uri.parse(widget.url), mode: LaunchMode.externalApplication);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: _hovered ? AppTheme.gold : idleBorder,
              width: 1.5,
            ),
          ),
          child: FaIcon(
            widget.faIcon,
            size: 16,
            color: _hovered ? AppTheme.gold : idleColor,
          ),
        ),
      ),
    );
  }
}

class GallerySection extends StatelessWidget {
  const GallerySection({super.key});

  @override
  Widget build(BuildContext context) {
    return const GalleryScreen();
  }
}

class _VideoModal extends StatefulWidget {
  const _VideoModal();

  @override
  State<_VideoModal> createState() => _VideoModalState();
}

class _VideoModalState extends State<_VideoModal> {
  late VideoPlayerController _controller;
  bool _initialized = false;
  bool _muted = true;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.asset('assets/videos/casona_final_con_musica.mp4')
      ..setLooping(false)
      ..setVolume(0)
      ..initialize().then((_) {
        if (mounted) {
          setState(() => _initialized = true);
          _controller.play();
        }
      });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _toggleMute() {
    setState(() => _muted = !_muted);
    _controller.setVolume(_muted ? 0 : 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 700;
    final modalWidth = isMobile ? screenWidth * 0.95 : screenWidth * 0.75;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: EdgeInsets.symmetric(horizontal: isMobile ? 10 : 60, vertical: 40),
      child: SizedBox(
        width: modalWidth,
        child: Stack(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: _initialized
                  ? AspectRatio(
                      aspectRatio: _controller.value.aspectRatio,
                      child: VideoPlayer(_controller),
                    )
                  : const AspectRatio(
                      aspectRatio: 16 / 9,
                      child: ColoredBox(
                        color: Colors.black,
                        child: Center(
                          child: CircularProgressIndicator(color: AppTheme.gold),
                        ),
                      ),
                    ),
            ),
            // Botón silencio/sonido
            Positioned(
              bottom: 12,
              left: 12,
              child: GestureDetector(
                onTap: _toggleMute,
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  padding: const EdgeInsets.all(8),
                  child: Icon(
                    _muted ? Icons.volume_off : Icons.volume_up,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
              ),
            ),
            // Botón cerrar
            Positioned(
              top: 8,
              right: 8,
              child: GestureDetector(
                onTap: () => Navigator.of(context).pop(),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  padding: const EdgeInsets.all(6),
                  child: const Icon(Icons.close, color: Colors.white, size: 22),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
