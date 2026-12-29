// Sélection d'un pion Ludo : un tap choisit le pion jouable le plus proche,
// sans devoir toucher exactement son dessin (utile quand il partage sa case).

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'ludo_layout.dart';

/// Distance maximale (en cases) entre le doigt et un pion jouable.
const double ludoPickRadius = 1.5;

/// Largeur minimale (en cases) d'un pion jouable, même sur une case partagée.
const double ludoPlayableMinSize = 0.72;

/// Hauteur du centre de la tête au-dessus de la pointe, en largeurs de pion.
const double _headRise = 0.7;

/// Largeur dessinée d'un pion, en cases. Un pion jouable est agrandi.
double ludoPawnWidth(double size, {required bool playable}) =>
    playable ? math.max(size, ludoPlayableMinSize) * 1.12 : size;

/// Pions jouables en dernier : ils sont dessinés au-dessus des autres.
List<PlacedToken> ludoDrawOrder(
  List<PlacedToken> placed,
  Set<String> playable,
) =>
    [
      ...placed.where((p) => !playable.contains(p.token.id)),
      ...placed.where((p) => playable.contains(p.token.id)),
    ];

/// Pion jouable le plus proche du point ([x], [y]) en cases, ou null.
/// La distance est mesurée sur tout le corps du pion, de la pointe à la tête.
String? ludoPickToken(
  double x,
  double y,
  Iterable<PlacedToken> placed,
  Set<String> playable,
) {
  String? best;
  var bestDistance = ludoPickRadius;
  for (final p in placed) {
    if (!playable.contains(p.token.id)) continue;
    final head = p.y - _headRise * ludoPawnWidth(p.size, playable: true);
    final dx = x - p.x;
    final dy = y - y.clamp(head, p.y);
    final distance = math.sqrt(dx * dx + dy * dy);
    if (distance <= bestDistance) {
      best = p.token.id;
      bestDistance = distance;
    }
  }
  return best;
}

/// Zone de tap du plateau entier (marge du cadre comprise).
class LudoPickArea extends StatelessWidget {
  const LudoPickArea({
    super.key,
    required this.margin,
    required this.unit,
    required this.placed,
    required this.playable,
    required this.onPick,
    required this.child,
  });

  /// Marge (px) entre le bord de la zone et le plateau.
  final double margin;

  /// Taille d'une case en px.
  final double unit;

  final List<PlacedToken> placed;
  final Set<String> playable;
  final ValueChanged<String> onPick;
  final Widget child;

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onTapUp: playable.isEmpty
            ? null
            : (details) {
                final at = details.localPosition;
                final id = ludoPickToken(
                  (at.dx - margin) / unit,
                  (at.dy - margin) / unit,
                  placed,
                  playable,
                );
                if (id != null) onPick(id);
              },
        child: child,
      );
}
