import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'card_flight.dart';

/// Un vol prévu : [child] part de [from] vers la position courante de [to] (#266).
/// [landingId] : identifiant de la carte qui arrive ; sa case reste vide jusqu'à l'arrivée.
class CardFlight {
  const CardFlight({
    required this.from,
    required this.to,
    this.child,
    this.sizedChild,
    this.frameChild,
    this.delay = Duration.zero,
    this.duration = const Duration(milliseconds: 300),
    this.hold = false,
    this.landingId,
    this.curve = Curves.easeInOutCubic,
  });

  final Rect from;
  final Rect? Function() to;
  final Widget? child;

  /// Carte dessinée à la taille du rectangle de vol (sans étirement) ; remplace [child].
  final Widget Function(Size size)? sizedChild;

  /// Cadre piloté à chaque image : reçoit le rect du moment et la progression t (0 à 1) ; remplace les autres.
  final Widget Function(Rect rect, double t)? frameChild;
  final Duration delay;
  final Duration duration;
  final bool hold;
  final String? landingId;

  /// Courbe du vol : décélération à l'arrivée pour les coups adverses (#1057).
  final Curve curve;
}

/// Case d'arrivée : vide (opacité 0) tant qu'une carte est en route vers elle (#266).
/// La taille ne change pas, donc la position reste mesurable.
class MaskedSlot extends StatelessWidget {
  const MaskedSlot({super.key, required this.hidden, required this.child});

  final bool hidden;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Opacity(opacity: hidden ? 0 : 1, child: child);
  }
}

/// Mouvements de cartes communs à tous les jeux (#266) : un seul code pour
/// Rami, Chkobba, Coinche, Domino et Ludo. Le jeu fournit ses vols, le moteur
/// gère le départ après rendu, le masque d'arrivée et le retrait du masque.
mixin CardMotionMixin<T extends StatefulWidget> on State<T> {
  /// Identifiants des cartes en route : leur case reste vide jusqu'à l'arrivée.
  final Set<String> landing = {};

  /// Cartes arrivées pas encore retirées de [landing] (#1598).
  final Set<String> _landed = {};

  /// Retire [id] de [landing] avec un seul rafraîchissement pour tous les vols
  /// terminés dans le même tour d'événements : un setState par carte reconstruisait l'écran à chaque atterrissage.
  void _releaseLanding(String id) {
    if (!mounted) return;
    final scheduled = _landed.isNotEmpty;
    _landed.add(id);
    if (scheduled) return;
    scheduleMicrotask(() {
      final ids = Set<String>.of(_landed);
      _landed.clear();
      if (!mounted) return;
      setState(() => landing.removeAll(ids));
    });
  }

  /// Lance [flights] après le rendu, quand les destinations existent.
  /// Les cases [CardFlight.landingId] sont masquées dès cet appel.
  /// [onSettled] est appelé quand tous les vols sont finis (ou tout de suite si le widget a disparu).
  void flyAfterRender(List<CardFlight> flights, {VoidCallback? onSettled}) {
    final ids = flights.map((f) => f.landingId).whereType<String>().toList();
    if (ids.isNotEmpty) {
      if (mounted) setState(() => landing.addAll(ids));
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        onSettled?.call();
        return;
      }
      final flown = <Future<void>>[];
      for (final flight in flights) {
        final id = flight.landingId;
        final done = flyCard(
          context: context,
          from: flight.from,
          to: flight.to,
          child: flight.child,
          sizedChild: flight.sizedChild,
          frameChild: flight.frameChild,
          delay: flight.delay,
          duration: flight.duration,
          hold: flight.hold,
          curve: flight.curve,
        );
        flown.add(done);
        if (id == null) continue;
        unawaited(done.whenComplete(() => _releaseLanding(id)));
      }
      if (onSettled != null) {
        unawaited(Future.wait(flown).whenComplete(onSettled));
      }
    });
  }
}
