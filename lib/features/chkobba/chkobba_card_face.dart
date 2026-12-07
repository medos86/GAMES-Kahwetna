import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../game/chkobba.dart';
import 'chkobba_parts/chkobba_corner_marker.dart';

/// Symbole de chaque couleur (même correspondance que suitSymbols du source).
String chkobbaSuitSymbol(ChkobbaSuit suit) => switch (suit) {
      ChkobbaSuit.deniers => '♦',
      ChkobbaSuit.coupes => '♥',
      ChkobbaSuit.epees => '♠',
      ChkobbaSuit.batons => '♣',
    };

/// Couleur de chaque couleur (suitColors du source : yellow-600, red-600, gray-800, amber-800).
Color chkobbaSuitColor(ChkobbaSuit suit) => switch (suit) {
      ChkobbaSuit.deniers => const Color(0xFFCA8A04),
      ChkobbaSuit.coupes => const Color(0xFFDC2626),
      ChkobbaSuit.epees => const Color(0xFF1F2937),
      ChkobbaSuit.batons => const Color(0xFF92400E),
    };

/// Libellé de valeur : 1 = A, 8 = D (dame), 9 = V (valet), 10 = R (roi).
String chkobbaRankLabel(int rank) => switch (rank) {
      1 => 'A',
      8 => 'D',
      9 => 'V',
      10 => 'R',
      _ => '$rank',
    };

/// Nom de fichier de l'enseigne dans assets/images/cards_cartoon/.
String _assetSuitName(ChkobbaSuit suit) => switch (suit) {
      ChkobbaSuit.deniers => 'carreau',
      ChkobbaSuit.coupes => 'coeur',
      ChkobbaSuit.epees => 'pique',
      ChkobbaSuit.batons => 'trèfle',
    };

const String _cardsFolder = 'assets/images/cards_cartoon';

/// Rayon des coins d'une carte Chkobba : face, dos et tas partagent la même valeur (#985).
const double chkobbaCardRadius = 12;

const String cardBackAsset = '$_cardsFolder/Chkobba_back.webp';

/// Chemins des 40 faces et du dos du jeu Chkobba.
List<String> chkobbaCardAssets() => <String>[
      cardBackAsset,
      for (final suit in ChkobbaSuit.values)
        for (var rank = 1; rank <= 10; rank++)
          chkobbaCardAsset(ChkobbaCard(suit: suit, rank: rank, id: '')),
    ];

/// Précharge faces et dos à l'ouverture de l'écran : le premier vol de carte
/// n'attend plus le décodage d'une image (même principe que Rami, #1056).
void precacheChkobbaCards(BuildContext context) {
  for (final path in chkobbaCardAssets()) {
    unawaited(
      precacheImage(AssetImage(path), context).catchError((Object _) {}),
    );
  }
}

/// Chemin de l'image cartoon d'une carte, par ex. assets/images/cards_cartoon/Chkobba_pique_08.webp.
String chkobbaCardAsset(ChkobbaCard card) {
  final num = card.rank.toString().padLeft(2, '0');
  return '$_cardsFolder/Chkobba_${_assetSuitName(card.suit)}_$num.webp';
}

/// Cartes sans bordure (#refonte) : pour l'instant les carreaux ; les autres enseignes gardent le contour BD.
bool chkobbaCardIsBorderless(ChkobbaCard card) =>
    card.suit == ChkobbaSuit.deniers;

/// Face d'une carte : image cartoon de la carte.
class ChkobbaCardFace extends StatelessWidget {
  const ChkobbaCardFace({
    super.key,
    required this.card,
    this.onTap,
    this.highlight = false,
    this.ringColor,
    this.marker,
  });

  final ChkobbaCard card;
  final VoidCallback? onTap;

  /// Anneau jaune (carte choisie).
  final bool highlight;

  /// Couleur de l'anneau (ex. rouge pour une prise ratée) ; prime sur [highlight].
  final Color? ringColor;

  /// Marqueur du coin haut droit (mode manuel, #1209), ou null.
  final ChkobbaMarkerKind? marker;

  @override
  Widget build(BuildContext context) {
    final ring = ringColor ?? (highlight ? const Color(0xFFFACC15) : null);
    // Carte sans bordure : pas de contour ni d'ombre dure, sauf si elle est sélectionnée.
    final borderless = chkobbaCardIsBorderless(card) && ring == null;
    final face = AspectRatio(
      aspectRatio: 480 / 707,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(chkobbaCardRadius),
          // Contour BD (#745) : trait noir épais et ombre dure ; anneau coloré si sélection.
          border: borderless
              ? null
              : Border.all(
                  color: ring ?? Colors.black,
                  width: ring != null ? 3.5 : 2.5,
                ),
          boxShadow: borderless
              ? null
              : const [BoxShadow(color: Colors.black, offset: Offset(0, 4))],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(chkobbaCardRadius),
          child: Image.asset(
            chkobbaCardAsset(card),
            fit: BoxFit.fill,
            gaplessPlayback: true,
            semanticLabel:
                '${chkobbaRankLabel(card.rank)} ${chkobbaSuitSymbol(card.suit)}',
          ),
        ),
      ),
    );

    final kind = marker;
    Widget marked = face;
    if (kind != null) {
      marked = Stack(
        children: [
          face,
          Positioned(
            top: 4,
            right: 4,
            child: ChkobbaCornerMarker(kind: kind),
          ),
        ],
      );
    }

    if (onTap == null) return marked;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: marked,
    );
  }
}

/// Dos d'une carte (main de l'adversaire).
/// [fullImage] : image entière, sans zoom ni recadrage (tas des gains, #987).
class ChkobbaCardBack extends StatelessWidget {
  const ChkobbaCardBack({super.key, this.fullImage = false});

  final bool fullImage;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 480 / 707,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(chkobbaCardRadius),
          boxShadow: const [
            BoxShadow(color: Colors.black, offset: Offset(0, 3)),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(chkobbaCardRadius),
          child: fullImage
              ? _backImage(BoxFit.contain)
              // Seule une partie centrale du dos est affichée (zoom) : le motif n'est plus écrasé.
              : Transform.scale(scale: 2, child: _backImage(BoxFit.cover)),
        ),
      ),
    );
  }

  Widget _backImage(BoxFit fit) => Image.asset(
        cardBackAsset,
        fit: fit,
        gaplessPlayback: true,
      );
}
