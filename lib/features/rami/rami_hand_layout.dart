import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../game/rami.dart' as rules;

/// Facteur d'agrandissement des cartes de la main (#314 : plus grandes, lisibles ; #1076 : encore plus).
const double ramiHandCardScale = 1.8;

/// Marges entre la main et le bord extérieur du tapis (#1076) : padding du tapis (8),
/// bordure noire (6) et espace sous la main (8). Au-delà, on touche la zone de la pub.
const double ramiFeltPadding = 8;
const double ramiFrameWidth = 6;
const double ramiHandRowBottomGap = 8;

/// Débordement vertical de la main sous le tapis : nul (#1416), la main reste dans le tapis.
const double ramiHandOverflow = 0;

/// Décalage horizontal de la main, en dp : 0, la main est centrée dans le tapis (#922, #1286).
const double ramiHandLeftShift = 0;

/// Décalage de la main vers le bas, en dp : nul (#1416).
const double ramiHandDownShift = 0;

/// Décalage de mon avatar vers le bas, en dp (#1286), pour le poser sur la bordure du tapis.
const double ramiMySeatDownShift = 8;

/// Taille de mon avatar quand c'est mon tour (agrandi) et quand il ne l'est pas (#1541).
const double ramiMySeatActiveAvatarSize = 40;
const double ramiMySeatBaseAvatarSize = 28;

/// Hauteur réservée à mon avatar sous la main (#1541) : fixe, quelle que soit sa taille,
/// pour que la main ne bouge pas quand l'avatar grandit.
const double ramiMySeatSlotHeight = ramiMySeatActiveAvatarSize + 12;

/// Décalage visuel de la main Rami : nul (#1416), la main ne dépasse jamais le tapis.
Offset ramiHandOffset() =>
    const Offset(-ramiHandLeftShift, ramiHandOverflow + ramiHandDownShift);

/// Décalage visuel de mon avatar, vers le bas (#1286).
Offset ramiMySeatOffset() => const Offset(0, ramiMySeatDownShift);

/// Descente de la pioche et de la défausse, en dp : elles s'éloignent du joueur de droite,
/// posé au milieu du bord droit du tapis (la bordure noire absorbe le débordement).
const double ramiPileDownShift = 8;

/// Décalage visuel de la pioche et de la défausse, vers le bas.
Offset ramiPileOffset() => const Offset(0, ramiPileDownShift);

/// Angle total de l'éventail de la main, en degrés : les cartes forment un arc, comme une main tenue.
const double ramiHandArcDegrees = 40;

/// Rayon de l'arc, en fraction de la largeur d'une carte : plus il est grand, plus l'arc est plat.
const double ramiHandArcRadiusRatio = 3;

/// Angle (en radians) de la carte [index] d'une main de [n] cartes, centrée sur 0.
double ramiHandArcAngle(int index, int n) {
  if (n <= 1) return 0;
  final stepRad = ramiHandArcDegrees * math.pi / 180 / (n - 1);
  return (index - (n - 1) / 2) * stepRad;
}

/// Descente verticale d'une carte inclinée de [angle] : les cartes des bords sont plus basses.
double ramiHandArcDrop(double angle, double cardWidth) =>
    cardWidth * ramiHandArcRadiusRatio * (1 - math.cos(angle));

/// Descente maximale (cartes des bords) : réserve la place sous la main.
double ramiHandArcMaxDrop(int n, double cardWidth) =>
    ramiHandArcDrop(ramiHandArcAngle(0, n), cardWidth);

/// Remontée d'une carte sélectionnée, en fraction de sa largeur (#906).
const double ramiSelectLift = 0.15;

/// Pioche et défausse, en fraction de la largeur d'une carte de la main (plus grandes qu'avant).
const double ramiPileScale = 0.6;

/// Largeur d'une carte de la pioche ou de la défausse.
double ramiPileWidth(double handWidth) => handWidth * ramiPileScale;

/// Écartement des cartes d'un paquet sur le tapis, en fraction de la largeur d'une carte.
const double ramiMeldStepRatio = 0.4;

/// Décalage entre deux cartes posées dans une même combinaison (#592).
const Duration ramiPoseStagger = Duration(milliseconds: 120);

/// Coin gauche de la carte n°[index] d'une combinaison dont le coin gauche est [left] (#592).
double ramiMeldSlotLeft(double left, double cardWidth, int index) =>
    left + cardWidth * ramiMeldStepRatio * index;

/// Délai de la carte n°[index] posée : les cartes d'un paquet volent une à une (#592).
Duration ramiPoseDelay(int index) => ramiPoseStagger * index;

/// Part du trajet d'un vol à partir de laquelle le paquet suivant peut partir (#1218).
/// 1.0 : le paquet suivant part quand le précédent est posé, donc jamais deux paquets en vol
/// en même temps (le chevauchement de #1057 faisait bloquer l'affichage avec 3 paquets ou plus).
const double ramiPackOverlap = 1.0;

/// Délai de chaque carte de paquets posés (#943) : un paquet part après le précédent,
/// et ses cartes volent une à une à [ramiPoseStagger] d'écart. Les paquets vides sont ignorés.
/// [flight] : durée d'un vol ; le paquet suivant part à [ramiPackOverlap] de ce trajet (#1057).
List<Duration> ramiPackDelays(
  List<int> packSizes, {
  Duration flight = const Duration(milliseconds: 800),
}) {
  final delays = <Duration>[];
  var start = Duration.zero;
  for (final size in packSizes) {
    if (size <= 0) continue;
    for (var i = 0; i < size; i++) {
      delays.add(start + ramiPoseStagger * i);
    }
    final lastStart = start + ramiPoseStagger * (size - 1);
    start = lastStart + flight * ramiPackOverlap;
  }
  return delays;
}

/// Instant où le dernier paquet posé est entièrement déposé (#1434) : la dernière carte a fini
/// son vol. Le jet à la défausse ne part qu'à partir de cet instant. Zéro si aucun paquet.
Duration ramiPacksEndDelay(
  List<int> packSizes, {
  Duration flight = const Duration(milliseconds: 800),
}) {
  var start = Duration.zero;
  var landed = Duration.zero;
  for (final size in packSizes) {
    if (size <= 0) continue;
    final lastStart = start + ramiPoseStagger * (size - 1);
    landed = lastStart + flight;
    start = lastStart + flight * ramiPackOverlap;
  }
  return landed;
}

/// Marge réelle d'un paquet sur le tapis : 4 px de padding + bordure de 2 px, de chaque côté (#453).
const double _meldPadding = 12;
const double _meldGap = 3;
const double _minTableCardWidth = 36;

/// Ouverture de l'emplacement de dépôt, en fraction de la largeur d'une carte : assez
/// large pour que la carte qui arrive se voie entre ses voisines (bug : 5e et 6e collées).
const double ramiGapRatio = 0.6;

/// Décalage horizontal de la carte [index] pendant un glissement : à partir de [gapAt],
/// les cartes s'écartent d'une ouverture fixe [ramiGapRatio] × [cardWidth].
/// [gapAt] vaut -1 quand il n'y a pas de dépôt dans la main.
double ramiGapOffset(int index, int gapAt, double cardWidth) =>
    gapAt >= 0 && index >= gapAt ? cardWidth * ramiGapRatio : 0;

/// Débordement toléré de la main, en largeur de carte, au-delà de [maxW] (#1248-1250).
/// Remis à 0 : la main ne sort plus de l'écran à droite, les cartes se resserrent au besoin.
const double ramiHandMaxOverflowCards = 0;

/// Pas entre deux cartes de la main (#896, #922, #1249) : 70 % de la largeur de carte,
/// sans resserrement tant que la main déborde de moins de [ramiHandMaxOverflowCards] carte.
/// La largeur de carte ne change jamais : seul le chevauchement varie. Pas de défilement.
double ramiHandStep(int n, double cardWidth, double maxW) {
  if (n <= 1) return 0;
  final natural = 0.7 * cardWidth;
  final room =
      (maxW + ramiHandMaxOverflowCards * cardWidth - cardWidth) / (n - 1);
  final step = room < natural ? room : natural;
  return step < 0 ? 0 : step;
}

/// Ordre de dessin de la main : de gauche à droite (chaque carte recouvre seulement la
/// précédente, donc les coins d'index restent visibles), la carte déplacée en dernier.
List<int> ramiDrawOrder(int count, int? dragged) {
  final order = <int>[];
  for (var j = 0; j < count; j++) {
    if (j != dragged) order.add(j);
  }
  if (dragged != null) order.add(dragged);
  return order;
}

double _meldWidth(int count, double cardWidth) =>
    cardWidth + cardWidth * ramiMeldStepRatio * (count - 1) + _meldPadding;

/// Range les paquets de [sizes] dans des rangées : chaque paquet va dans la première rangée
/// où il tient, donc les trous du haut sont remplis. Renvoie, pour chaque paquet, l'index de
/// sa rangée. Renvoie null si un paquet seul ne tient pas dans [areaWidth].
List<int>? ramiPackMelds(List<int> sizes, double cardWidth, double areaWidth) {
  final rowUsed = <double>[];
  final rowOf = <int>[];
  for (final count in sizes) {
    final width = _meldWidth(count, cardWidth);
    if (width > areaWidth) return null;
    var placed = -1;
    for (var r = 0; r < rowUsed.length; r++) {
      if (rowUsed[r] + _meldGap + width <= areaWidth) {
        placed = r;
        break;
      }
    }
    if (placed == -1) {
      rowUsed.add(width);
      placed = rowUsed.length - 1;
    } else {
      rowUsed[placed] += _meldGap + width;
    }
    rowOf.add(placed);
  }
  return rowOf;
}

/// Ordre d'affichage des paquets, groupés par rangée (ordre d'origine conservé dans chaque
/// rangée) : un Wrap reproduit alors exactement le rangement de [ramiPackMelds].
List<int> ramiPackedOrder(List<int> rowOf) {
  final order = List<int>.generate(rowOf.length, (i) => i);
  order.sort((a, b) {
    final byRow = rowOf[a].compareTo(rowOf[b]);
    return byRow != 0 ? byRow : a.compareTo(b);
  });
  return order;
}

/// Nombre de rangées nécessaires pour ranger les paquets de [sizes]. Renvoie null si un
/// paquet seul ne tient pas dans [areaWidth].
int? ramiMeldRows(List<int> sizes, double cardWidth, double areaWidth) {
  final rowOf = ramiPackMelds(sizes, cardWidth, areaWidth);
  if (rowOf == null) return null;
  if (rowOf.isEmpty) return 0;
  return rowOf.reduce((a, b) => a > b ? a : b) + 1;
}

/// Emprise de la pioche et de la défausse posées sur le tapis, en bas à droite (#1236).
class RamiPileFootprint {
  const RamiPileFootprint({required this.width, required this.height});

  final double width;
  final double height;

  static const none = RamiPileFootprint(width: 0, height: 0);
}

/// Hauteur de la pioche et de la défausse empilées pour une pile de [pileWidth] :
/// deux cartes de 1,4 × leur largeur, séparées de 12 px (voir `_piles`).
double ramiPileStackHeight(double pileWidth) => pileWidth * 1.4 * 2 + 12;

/// Largeur utile de la rangée [row] (#1236) : une rangée qui touche la pile, en bas du tapis,
/// s'arrête à gauche de la pile ; les rangées au-dessus gardent toute la largeur.
double _rowWidth(
  int row,
  double cardWidth,
  double areaWidth,
  double areaHeight,
  RamiPileFootprint pile,
) {
  if (pile.width <= 0) return areaWidth;
  final rowHeight = cardWidth * 1.4 + _meldPadding;
  final rowBottom = row * (rowHeight + _meldGap) + rowHeight;
  final pileTop = areaHeight - pile.height;
  return rowBottom > pileTop ? areaWidth - pile.width - _meldGap : areaWidth;
}

/// Comme [ramiPackMelds], mais en tenant compte de la pile posée sur le tapis (#1236) :
/// les paquets remplissent d'abord les rangées du haut, puis la place à gauche de la pile.
/// Renvoie null si un paquet seul ne tient dans la rangée la plus large.
List<int>? ramiPackMeldsAround(
  List<int> sizes,
  double cardWidth,
  double areaWidth,
  double areaHeight,
  RamiPileFootprint pile,
) {
  double avail(int row) =>
      _rowWidth(row, cardWidth, areaWidth, areaHeight, pile);
  final rowUsed = <double>[];
  final rowOf = <int>[];
  for (final count in sizes) {
    final width = _meldWidth(count, cardWidth);
    var placed = -1;
    for (var r = 0; r < rowUsed.length; r++) {
      if (rowUsed[r] + _meldGap + width <= avail(r)) {
        placed = r;
        break;
      }
    }
    if (placed == -1) {
      final r = rowUsed.length;
      if (width > avail(r)) return null;
      rowUsed.add(width);
      placed = r;
    } else {
      rowUsed[placed] += _meldGap + width;
    }
    rowOf.add(placed);
  }
  return rowOf;
}

/// Largeur de carte du tapis : la plus grande (entre le minimum et [maxWidth]) pour que
/// tous les paquets tiennent dans la zone [areaWidth] × [areaHeight], pile comprise (#1236).
double ramiTableCardWidth(
  List<int> sizes,
  double areaWidth,
  double areaHeight,
  double maxWidth, {
  RamiPileFootprint pile = RamiPileFootprint.none,
}) {
  if (sizes.isEmpty) return maxWidth;
  bool fits(double w) {
    final rowOf = ramiPackMeldsAround(sizes, w, areaWidth, areaHeight, pile);
    if (rowOf == null) return false;
    final rows = rowOf.reduce((a, b) => a > b ? a : b) + 1;
    final height = rows * (w * 1.4 + _meldPadding) + (rows - 1) * _meldGap;
    return height <= areaHeight;
  }

  if (!fits(_minTableCardWidth)) return _minTableCardWidth;
  if (fits(maxWidth)) return maxWidth;
  var lo = _minTableCardWidth;
  var hi = maxWidth;
  for (var i = 0; i < 20; i++) {
    final mid = (lo + hi) / 2;
    if (fits(mid)) {
      lo = mid;
    } else {
      hi = mid;
    }
  }
  return lo;
}

/// Coup d'un adversaire (#316) : détecté en comparant l'état avant et après.
enum RamiAiMove { recycle, drawStock, takeDiscard, discard }

/// Nombre de cartes animées lors d'un recyclage de la défausse (au plus ce nombre, pour rester fluide).
const int ramiRecycleVisualCards = 6;

/// Distribution (#876) : un tour de table dure [ramiDealStep] par carte ; dans un tour,
/// chaque siège attend [ramiDealSeatStagger] de plus. Chaque carte vole [ramiDealFlight].
const Duration ramiDealStep = Duration(milliseconds: 340);
const Duration ramiDealSeatStagger = Duration(milliseconds: 100);
const Duration ramiDealFlight = Duration(milliseconds: 520);

/// Instant de départ de chaque carte distribuée, depuis le début de la distribution, dans l'ordre du tour de table.
/// [handSizes] : nombre de cartes de chaque siège (indexé par siège) ; [seatOrder] : ordre de distribution.
/// Même calcul que l'animation, pour que le son d'une carte parte exactement quand elle vole (#1446).
List<Duration> ramiDealDelays(List<int> handSizes, List<int> seatOrder) {
  final rounds = handSizes.fold<int>(0, math.max);
  return [
    for (var k = 0; k < rounds; k++)
      for (var i = 0; i < seatOrder.length; i++)
        if (k < handSizes[seatOrder[i]])
          ramiDealStep * k + ramiDealSeatStagger * i,
  ];
}

/// Décalage entre deux cartes qui reviennent de la défausse vers la pioche.
const Duration ramiRecycleStagger = Duration(milliseconds: 70);

/// Vol d'une carte de la défausse vers la pioche.
const Duration ramiRecycleFlight = Duration(milliseconds: 350);

/// Nombre de cartes à animer pour un recyclage de [discardSize] cartes (0 : rien à animer).
int ramiRecycleFlightCount(int discardSize) {
  final movable = discardSize - 1; // la carte du dessus reste à la défausse
  if (movable <= 0) return 0;
  return movable < ramiRecycleVisualCards ? movable : ramiRecycleVisualCards;
}

/// Durée totale d'un recyclage animé : la pioche part une fois le recyclage terminé.
Duration ramiRecycleTotal(int flightCount) => flightCount == 0
    ? Duration.zero
    : ramiRecycleStagger * (flightCount - 1) + ramiRecycleFlight;

/// Cartes de [ids] présentes sur le tapis de [state], groupées par paquet (#943).
/// Un paquet sans carte retenue n'apparaît pas.
List<List<rules.RamiCard>> ramiPacksAmong(
  rules.RamiState state,
  Set<String> ids,
) {
  final packs = <List<rules.RamiCard>>[];
  for (final meld in state.table) {
    final picked = [
      for (final card in meld.cards)
        if (ids.contains(card.id)) card,
    ];
    if (picked.isNotEmpty) packs.add(picked);
  }
  return packs;
}

/// Cartes posées sur le tapis par l'adversaire qui vient de jouer (#878), groupées par
/// paquet dans l'ordre du tapis (#943). Vide pendant son propre tour.
List<List<rules.RamiCard>> ramiNewTablePacks(
  rules.RamiState prev,
  rules.RamiState next,
) {
  if (prev.turn == 0) return const [];
  final before = {
    for (final meld in prev.table)
      for (final card in meld.cards) card.id,
  };
  final fresh = {
    for (final meld in next.table)
      for (final card in meld.cards)
        if (!before.contains(card.id)) card.id,
  };
  return ramiPacksAmong(next, fresh);
}

/// Cartes posées sur le tapis par l'adversaire qui vient de jouer (#878) : celles
/// absentes du tapis précédent, dans l'ordre des paquets. Vide pendant son propre tour.
List<rules.RamiCard> ramiNewTableCards(
  rules.RamiState prev,
  rules.RamiState next,
) {
  return [for (final pack in ramiNewTablePacks(prev, next)) ...pack];
}

/// Coups joués par l'adversaire qui vient de jouer (`prev.turn`), pour animer sa pioche
/// et sa défausse. Vide si c'était le tour du joueur ou si rien n'a bougé dans la pioche/défausse.
List<RamiAiMove> ramiAiMoves(rules.RamiState prev, rules.RamiState next) {
  if (prev.turn == 0) return const [];
  final moves = <RamiAiMove>[];
  // Recyclage : la défausse redevient pioche avant la pioche de l'adversaire (#646).
  final recycled = next.recycles > prev.recycles;
  if (recycled) moves.add(RamiAiMove.recycle);
  if (recycled || next.stock.length < prev.stock.length) {
    moves.add(RamiAiMove.drawStock);
  }
  // Après un recyclage, la défausse ne garde que sa carte du dessus : ce n'est pas une prise.
  if (!recycled) {
    if (next.discard.length < prev.discard.length) {
      moves.add(RamiAiMove.takeDiscard);
    } else if (next.discard.length > prev.discard.length) {
      moves.add(RamiAiMove.discard);
    }
  }
  return moves;
}

/// Vol des cartes qui quittent la main ? Non quand le geste est un glisser-déposer :
/// seule la pose par bouton (ou tap) anime le départ (#944).
bool ramiShouldFlyLeaving({
  required bool silentDrop,
  required bool hasLeaving,
}) =>
    !silentDrop && hasLeaving;

/// Carte visée par un relâchement dans la main, hors de toute carte (#1170) : la dernière
/// carte affichée, sauf la carte glissée. Null si la main ne contient rien d'autre.
String? ramiHandFallbackId(List<String> ids, String? draggedId) {
  for (var i = ids.length - 1; i >= 0; i--) {
    if (ids[i] != draggedId) return ids[i];
  }
  return null;
}

/// Débordement horizontal de la carte la plus inclinée de la main (#1164) : une carte tournée
/// autour de son bas sort de sa case sur le côté. La main est réduite de ce débordement de
/// chaque côté pour que la carte la plus à gauche reste dans l'écran.
double ramiHandSideInset(int n, double cardWidth) {
  final angle = ramiHandArcAngle(0, n).abs();
  final height = cardWidth * 1.4;
  final inset =
      height * math.sin(angle) - cardWidth / 2 * (1 - math.cos(angle));
  return inset < 0 ? 0 : inset;
}

/// Largeur utile de la main (#1416) : la largeur du tapis moins le débordement d'une carte
/// inclinée de chaque côté, pour que la main, centrée, ne dépasse jamais le tapis.
double ramiHandAvailableWidth(double maxW, double inset) =>
    math.max(0.0, maxW - 2 * inset);

/// Décalage à gauche de la main (#1416) : la main est centrée dans le tapis, marges égales
/// à gauche et à droite. Les cartes se chevauchent, mais ne dépassent jamais.
double ramiHandCenterPad(double inset, double avail, double total) =>
    inset + math.max(0.0, (avail - total) / 2);

/// Boîte englobante de points à l'écran (#1408) : une carte tournée n'occupe pas sa case
/// d'origine, il faut donc prendre les quatre coins transformés pour la détection du glisser.
Rect ramiBoundingRect(Iterable<Offset> points) {
  var left = double.infinity;
  var top = double.infinity;
  var right = double.negativeInfinity;
  var bottom = double.negativeInfinity;
  for (final p in points) {
    left = math.min(left, p.dx);
    top = math.min(top, p.dy);
    right = math.max(right, p.dx);
    bottom = math.max(bottom, p.dy);
  }
  return Rect.fromLTRB(left, top, right, bottom);
}

/// Pioche et défausse toujours fixes (#1200) : repères stables pendant toute la partie.
bool ramiPilesVisible({
  required bool canDraw,
  required bool dragging,
  required bool landing,
}) =>
    true;

/// Boutons d'action du tapis affichés seulement quand il y en a au moins un (#1168).
bool ramiActionsVisible(int count) => count > 0;

/// Loupe au toucher : un appui maintenu sur une carte de la main l'affiche agrandie au-dessus
/// de la main. Le délai évite le conflit avec le glisser-déposer (qui démarre dès 8 px).
const Duration ramiLoupeDelay = Duration(milliseconds: 350);

/// Agrandissement de la loupe, en multiple de la largeur d'une carte de la main.
const double ramiLoupeScale = 1.6;

/// Marge entre la loupe et la carte, et entre la loupe et le bord de l'écran, en dp.
const double ramiLoupeGap = 12;

/// Largeur de la loupe pour une carte de la main de largeur [cardWidth].
double ramiLoupeWidth(double cardWidth) => cardWidth * ramiLoupeScale;

/// Diamètre de la loupe ronde, en multiple de la largeur d'une carte de la main.
const double ramiLoupeDiameterFactor = 2.6;

/// Diamètre de la loupe pour une carte de la main de largeur [cardWidth].
double ramiLoupeDiameter(double cardWidth) =>
    cardWidth * ramiLoupeDiameterFactor;

/// Coin gauche d'une carte de la main dans la loupe (carte agrandie de [ramiLoupeWidth]).
/// Le doigt garde sa place dans la loupe ; les cartes voisines s'écartent proportionnellement
/// à l'agrandissement, donc la loupe montre la bande de la main autour du doigt.
double ramiLoupeStripLeft({
  required double cardCentreX,
  required double fingerX,
  required double circleCentreX,
  required double cardWidth,
  required double diameter,
}) {
  final magnified = ramiLoupeWidth(cardWidth);
  final fingerInCircle = diameter / 2 + (fingerX - circleCentreX);
  return fingerInCircle +
      (cardCentreX - fingerX) * ramiLoupeScale -
      magnified / 2;
}

/// Coin haut-gauche de la loupe : centrée sur la carte, au-dessus d'elle, et ramenée dans
/// l'écran si elle en sort. [cardCentre] est le centre de la carte à l'écran, [cardHeight]
/// sa hauteur affichée.
Offset ramiLoupeTopLeft({
  required Offset cardCentre,
  required double cardHeight,
  required double loupeWidth,
  required Size screen,
}) {
  final loupeHeight = loupeWidth * 1.4;
  final left = cardCentre.dx - loupeWidth / 2;
  final top = cardCentre.dy - cardHeight / 2 - ramiLoupeGap - loupeHeight;
  final maxLeft = screen.width - loupeWidth - ramiLoupeGap;
  final maxTop = screen.height - loupeHeight - ramiLoupeGap;
  return Offset(
    math.min(math.max(left, ramiLoupeGap), math.max(ramiLoupeGap, maxLeft)),
    math.min(math.max(top, ramiLoupeGap), math.max(ramiLoupeGap, maxTop)),
  );
}

/// Hauteur de la loupe ronde au-dessus du doigt, pour que le doigt ne la cache pas.
const double ramiLoupeLift = 56;

/// Coin haut-gauche de la loupe ronde de [diameter] : centrée sur le doigt, au-dessus de lui,
/// et ramenée dans l'écran.
Offset ramiLoupeCircleTopLeft({
  required Offset finger,
  required double diameter,
  required Size screen,
}) {
  final left = finger.dx - diameter / 2;
  final top = finger.dy - ramiLoupeLift - diameter;
  final maxLeft = screen.width - diameter - ramiLoupeGap;
  final maxTop = screen.height - diameter - ramiLoupeGap;
  return Offset(
    math.min(math.max(left, ramiLoupeGap), math.max(ramiLoupeGap, maxLeft)),
    math.min(math.max(top, ramiLoupeGap), math.max(ramiLoupeGap, maxTop)),
  );
}

/// Carte de la main sous le doigt : la plus proche en horizontal, si le doigt est dans la main
/// (à [ramiLoupeGap] près). Null hors de la main.
String? ramiLoupeCardAt(Offset finger, Map<String, Rect> hand) {
  if (hand.isEmpty) return null;
  final area = hand.values.reduce((a, b) => a.expandToInclude(b));
  if (!area.inflate(ramiLoupeGap).contains(finger)) return null;
  String? best;
  var bestDistance = double.infinity;
  hand.forEach((id, rect) {
    final distance = (rect.center.dx - finger.dx).abs();
    if (distance < bestDistance) {
      bestDistance = distance;
      best = id;
    }
  });
  return best;
}
