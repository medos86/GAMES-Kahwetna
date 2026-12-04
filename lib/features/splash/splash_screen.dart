import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/app/app_identity.dart';
import '../../core/strings.dart';
import '../../core/theme/comic_palette.dart';
import '../menu/menu_models.dart';
import '../../widgets/game_safe_area.dart';

/// Écran d'ouverture : fond désert (sans iguanes), titre et message, puis passage au widget `next`.
/// La table (image de fond) zoome doucement pendant l'ouverture et le titre rebondit à l'entrée.
/// Un appui sur l'écran passe directement à la suite.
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

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  Timer? _timer;
  bool _leaving = false;

  /// Table : zoom lent et dérive du cadrage pendant toute l'ouverture.
  late final AnimationController _tableCtrl;

  /// Titre : entrée en rebond (zoom élastique et fondu), une seule fois.
  late final AnimationController _titleCtrl;

  @override
  void initState() {
    super.initState();
    _tableCtrl = AnimationController(vsync: this, duration: widget.duration)
      ..forward();
    _titleCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..forward();
    _timer = Timer(widget.duration, _goNext);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _tableCtrl.dispose();
    _titleCtrl.dispose();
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

  /// Image de la table, zoomée lentement et décalée pendant l'ouverture.
  Widget _animatedTable() {
    return AnimatedBuilder(
      animation: _tableCtrl,
      builder: (context, child) {
        final t = Curves.easeInOut.transform(_tableCtrl.value);
        return Transform.scale(
          scale: 1.0 + 0.08 * t,
          alignment: Alignment(-0.15 + 0.3 * t, 0),
          child: child,
        );
      },
      child: _tableImage(),
    );
  }

  Widget _tableImage() {
    return Image.asset(
      kSplashBackgroundAsset,
      fit: BoxFit.cover,
      alignment: Alignment.center,
      errorBuilder: (_, error, __) => ColoredBox(
        color: const Color(0xFF2BB8EA),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(16),
            // Diagnostic temporaire : affiche la raison exacte si l'image ne se charge pas.
            child: Text(
              'Fond introuvable : $error',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white, fontSize: 12),
            ),
          ),
        ),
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

  /// Titre qui rebondit à l'entrée (élastique) puis reste fixe.
  Widget _animatedTitle(double size) {
    final scale = CurvedAnimation(
      parent: _titleCtrl,
      curve: Curves.elasticOut,
    );
    final fade = CurvedAnimation(
      parent: _titleCtrl,
      curve: const Interval(0, 0.4, curve: Curves.easeOut),
    );
    return FadeTransition(
      opacity: fade,
      child: ScaleTransition(
        scale: Tween<double>(begin: 0.4, end: 1).animate(scale),
        child: _comicTitle(size),
      ),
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
              _animatedTable(),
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
                    _animatedTitle(64),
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
