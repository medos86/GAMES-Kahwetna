import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/app/app_identity.dart';
import '../../core/strings.dart';
import '../../core/theme/comic_palette.dart';
import '../../widgets/game_safe_area.dart';
import 'splash_scene.dart';

/// Écran d'ouverture statique : fond désert (sans iguanes), titre et message, puis passage au widget `next`.
/// Aucune animation sur l'écran. Un appui sur l'écran passe directement à la suite.
class SplashScreen extends StatefulWidget {
  const SplashScreen({
    super.key,
    required this.next,
    this.duration = const Duration(milliseconds: 2400),
  });

  final Widget next;
  final Duration duration;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  Timer? _timer;
  bool _leaving = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(widget.duration, _goNext);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _goNext() {
    if (_leaving || !mounted) return;
    _leaving = true;
    _timer?.cancel();
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 500),
        pageBuilder: (_, __, ___) => widget.next,
        transitionsBuilder: (_, animation, __, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  /// Titre BD, même style que le menu principal : Bangers jaune à contour d'encre.
  Widget _comicTitle(double size) {
    final base = TextStyle(
      fontFamily: 'Bangers',
      fontSize: size,
      height: 1,
      letterSpacing: 1,
    );
    return Stack(
      alignment: Alignment.center,
      children: [
        Text(
          kAppName,
          textAlign: TextAlign.center,
          style: base.copyWith(
            foreground: Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = size * 0.12
              ..strokeJoin = StrokeJoin.round
              ..color = ComicPalette.ink,
          ),
        ),
        Text(
          kAppName,
          textAlign: TextAlign.center,
          style: base.copyWith(color: ComicPalette.yellow),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _goNext,
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1,
        child: Scaffold(
          backgroundColor: const Color(0xFF2BB8EA),
          body: Stack(
            fit: StackFit.expand,
            children: [
              const SplashTableScene(),
              // Voile léger pour lire le titre sur le fond.
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0x33063A6B),
                      Color(0x00000000),
                      Color(0x99101638),
                    ],
                  ),
                ),
              ),
              GameSafeArea(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _comicTitle(64),
                    const Spacer(),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 24),
                      child: Text(
                        Strings.splashTap,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: Color(0xCCFFFFFF),
                        ),
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.only(bottom: 4),
                      child: Text(
                        'v$kAppVersion',
                        key: ValueKey('splash_version'),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: Color(0x99FFFFFF),
                        ),
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.only(bottom: 16),
                      child: Text(
                        'MB Technologies',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.5,
                          color: Color(0xB3FFFFFF),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
