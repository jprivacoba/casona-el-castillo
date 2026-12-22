import 'package:flutter/material.dart';
import 'theme.dart';

class HomeScreen extends StatefulWidget {
  final VoidCallback? onContactTap;
  final VoidCallback? onVideoTap;
  const HomeScreen({super.key, this.onContactTap, this.onVideoTap});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 700;
    // Alta, pero dejando asomar la franja de cifras que va debajo.
    final screenHeight = MediaQuery.of(context).size.height;
    final heroHeight = isMobile
        ? (screenHeight - 64).clamp(480.0, 620.0)
        : (screenHeight - 180).clamp(520.0, 720.0);
    final titleSize = isMobile ? 42.0 : 68.0;

    return Stack(
      children: [
        // Foto real de un evento en la carpa (el video queda en "Ver video")
        SizedBox(
          height: heroHeight,
          width: double.infinity,
          child: Image.asset(
            'assets/images/carpa/carpa_new21.jpg',
            fit: BoxFit.cover,
            cacheWidth: 1920,
          ),
        ),
        // Gradiente oscuro
        Container(
          height: heroHeight,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0x55000000),
                Color(0xAA000000),
              ],
            ),
          ),
        ),
        // Contenido centrado
        SizedBox(
          height: heroHeight,
          child: Center(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: isMobile ? 24 : 40),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Línea decorativa + label
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(2),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(width: isMobile ? 24 : 40, height: 1, color: AppTheme.gold),
                        const SizedBox(width: 12),
                        Text(
                          'CENTRO DE EVENTOS · CHILE',
                          style: TextStyle(
                            color: AppTheme.gold,
                            fontSize: isMobile ? 9 : 11,
                            letterSpacing: isMobile ? 2.5 : 3.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Container(width: isMobile ? 24 : 40, height: 1, color: AppTheme.gold),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Casona Fundo\nEl Castillo',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.displayLarge?.copyWith(
                          color: Colors.white,
                          fontSize: titleSize,
                          height: 1.05,
                          shadows: const [
                            Shadow(
                              color: Color(0x88000000),
                              blurRadius: 20,
                              offset: Offset(0, 4),
                            ),
                          ],
                        ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Historia, naturaleza y elegancia\nen un parque francés centenario.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: const Color(0xCCFFFFFF),
                      fontSize: isMobile ? 14 : 16,
                      height: 1.6,
                      letterSpacing: 0.3,
                    ),
                  ),
                  const SizedBox(height: 28),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 16,
                    runSpacing: 12,
                    children: [
                      FilledButton(
                        onPressed: widget.onContactTap,
                        style: FilledButton.styleFrom(
                          backgroundColor: AppTheme.gold,
                          foregroundColor: Colors.white,
                          padding: EdgeInsets.symmetric(
                            horizontal: isMobile ? 28 : 40,
                            vertical: 18,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        child: Text(
                          'COTIZA TU FECHA',
                          style: TextStyle(
                            fontSize: isMobile ? 12 : 13,
                            letterSpacing: 2,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: widget.onVideoTap,
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.white,
                          padding: EdgeInsets.symmetric(
                            horizontal: isMobile ? 20 : 28,
                            vertical: 14,
                          ),
                        ),
                        icon: const Icon(Icons.play_circle_outline, color: AppTheme.gold, size: 20),
                        label: Text(
                          'VER VIDEO',
                          style: TextStyle(
                            fontSize: isMobile ? 11 : 12,
                            letterSpacing: 2,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
