import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../game/chkobba.dart';

/// Symbole de chaque couleur (même correspondance que suitSymbols du source).
String chkobbaSuitSymbol(Suit suit) => switch (suit) {
      Suit.deniers => '♦',
      Suit.coupes => '♥',
      Suit.epees => '♠',
      Suit.batons => '♣',
    };

/// Couleur de chaque couleur (suitColors du source : yellow-600, red-600, gray-800, amber-800).
Color chkobbaSuitColor(Suit suit) => switch (suit) {
      Suit.deniers => const Color(0xFFCA8A04),
      Suit.coupes => const Color(0xFFDC2626),
      Suit.epees => const Color(0xFF1F2937),
      Suit.batons => const Color(0xFF92400E),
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
String _assetSuitName(Suit suit) => switch (suit) {
      Suit.deniers => 'carreau',
      Suit.coupes => 'coeur',
      Suit.epees => 'pique',
      Suit.batons => 'trèfle',
    };

const String _cardsFolder = 'assets/images/cards_cartoon';

/// Rayon des coins d'une carte Chkobba : face, dos et tas partagent la même valeur (#985).
const double chkobbaCardRadius = 12;

const String cardBackAsset = '$_cardsFolder/Chkobba_back.webp';

/// Chemins des 40 faces et du dos du jeu Chkobba.
List<String> chkobbaCardAssets() => <String>[
      cardBackAsset,
      for (final suit in Suit.values)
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

/// Épaisseur du petit contour autour des cartes (fin, discret).
const double chkobbaCardContourWidth = 1.2;

/// Couleur du petit contour : noir atténué pour détacher la carte du tapis.
const Color chkobbaCardContourColor = Color(0x99000000);

/// Cartes sans contour BD épais (#1478) : toutes les enseignes ont un petit contour fin.
bool chkobbaCardIsBorderless(ChkobbaCard card) => false;

/// Ombres d'une face : halo lumineux autour de la carte sélectionnée (#1525),
/// ombre dure du contour BD sinon. `null` quand la carte est sans bordure et non sélectionnée.
List<BoxShadow>? chkobbaCardShadows({required bool borderless, Color? ring}) {
  final glow = ring == null
      ? const <BoxShadow>[]
      : <BoxShadow>[
          // Cœur lumineux serré, puis halo diffus : effet « encerclée de lumière ».
          BoxShadow(
            color: ring.withValues(alpha: 0.95),
            blurRadius: 14,
            spreadRadius: 2,
          ),
          BoxShadow(
            color: ring.withValues(alpha: 0.55),
            blurRadius: 32,
            spreadRadius: 6,
          ),
        ];
  if (borderless) return glow.isEmpty ? null : glow;
  return [
    ...glow,
    const BoxShadow(color: Colors.black, offset: Offset(0, 4)),
  ];
}

/// Face d'une carte : image cartoon de la carte.
class ChkobbaCardFace extends StatelessWidget {
  const ChkobbaCardFace({
    super.key,
    required this.card,
    this.onTap,
    this.highlight = false,
    this.ringColor,
  });

  final ChkobbaCard card;
  final VoidCallback? onTap;

  /// Anneau jaune (carte choisie).
  final bool highlight;

  /// Couleur de l'anneau (ex. rouge pour une prise ratée) ; prime sur [highlight].
  final Color? ringColor;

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
                  color: ring ?? chkobbaCardContourColor,
                  width: ring != null ? 3.5 : chkobbaCardContourWidth,
                ),
          boxShadow: chkobbaCardShadows(borderless: borderless, ring: ring),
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

    final marked = face;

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
