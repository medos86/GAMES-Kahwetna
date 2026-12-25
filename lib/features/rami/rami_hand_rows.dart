import 'dart:math' as math;

import 'rami_hand_layout.dart';
import 'rami_hand_links.dart';

/// Au-delà de ce nombre de cartes, la main passe sur deux rangées (#2209).
const int ramiHandSingleRowMax = 8;

/// Descente de la rangée de devant sous celle du fond, en largeur de carte : assez pour
/// que la valeur et la couleur des cartes du fond restent lisibles.
const double ramiHandRowOffset = 0.72;

/// Courbure d'une rangée, en part de l'éventail à une rangée : plus douce, plus lisible.
const double ramiHandRowArcRatio = 0.3;

/// Hauteur du saut d'une carte qui change de place, en largeur de carte.
const double ramiHandHopRatio = 0.35;

/// Nombre de cartes de la rangée du fond, ou 0 si la main tient sur une rangée.
/// [joinedToNext] : voir [ramiHandLinkedLefts]. La coupure évite de couper un paquet lié.
int ramiHandTopCount(List<bool> joinedToNext, {bool twoRows = true}) {
  final n = joinedToNext.length + 1;
  if (!twoRows || n <= ramiHandSingleRowMax) return 0;
  final half = (n + 1) ~/ 2;
  for (final shift in const [0, -1, 1, -2, 2]) {
    if (!joinedToNext[half + shift - 1]) return half + shift;
  }
  return half;
}

/// Angle de la carte [index] d'une rangée de [n] cartes.
double ramiHandRowAngle(int index, int n) =>
    ramiHandArcAngle(index, n) * ramiHandRowArcRatio;

/// Hauteur réservée à la main sur deux rangées : la descente réelle d'une rangée, sans
/// marge en plus, pour laisser le tapis aux paquets.
double ramiHandTwoRowsHeight(double width, int backCount, int frontCount) {
  double drop(int n) => ramiHandArcDrop(ramiHandRowAngle(0, n), width);
  return width * (1.4 + ramiSelectLift + ramiHandRowOffset) +
      math.max(drop(backCount), drop(frontCount));
}

/// Coins gauches des cartes d'une rangée, centrée dans [maxW]. [gapAt] ouvre
/// l'emplacement de dépôt avant cette carte (-1 : aucun).
List<double> ramiHandRowLefts({
  required List<bool> joinedToNext,
  required int count,
  required double width,
  required double maxW,
  int gapAt = -1,
}) {
  if (count == 0) return const [];
  // Débordement de la carte du bord, pour l'angle maximal d'une rangée.
  final inset = ramiHandSideInset(2, width) * ramiHandRowArcRatio;
  final avail = ramiHandAvailableWidth(maxW, inset);
  final gap = gapAt >= 0 ? width * ramiGapRatio : 0.0;
  final List<double> relative;
  if (gapAt < 0 && joinedToNext.contains(true)) {
    relative = ramiHandLinkedLefts(joinedToNext, width, avail);
  } else {
    final step = ramiHandStep(count, width, avail - gap);
    relative = [for (var i = 0; i < count; i++) i * step];
  }
  final pad = ramiHandCenterPad(inset, avail, relative.last + width + gap);
  return [
    for (var i = 0; i < count; i++)
      pad + relative[i] + ramiGapOffset(i, gapAt, width),
  ];
}
