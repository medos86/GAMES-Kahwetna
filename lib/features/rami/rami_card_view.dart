import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../game/rami.dart' as rules;
import '../../core/theme/comic_palette.dart';
import '../../core/strings.dart';

/// Dossier des images du jeu Rami (CC0, voir ATTRIBUTIONS.md). Distinct de cards_cartoon (Chkobba).
const String ramiCardsFolder = 'assets/images/cards_rami';

/// Dos de carte utilisé pour la pioche et la main adverse.
const String ramiCardBackAsset = '$ramiCardsFolder/card_back_red.webp';

/// Dos bleu : le premier jeu de 52 cartes (#372).
const String ramiCardBackBlueAsset = '$ramiCardsFolder/card_back_blue.webp';

/// Dos de la pioche : celui de la carte du dessus (#1516). La pioche mélange ainsi
/// les dos rouges et bleus. Pioche vide : dos rouge par défaut.
String ramiStockBackAsset(List<rules.RamiCard> stock) =>
    stock.isEmpty ? ramiCardBackAsset : ramiBackAssetOf(stock.last);

/// Dos d'une carte distribuée à un adversaire : celui de son propre jeu, pour que la
/// distribution mélange les dos bleus et rouges comme le paquet (bug #1553).
String ramiDealBackAsset(rules.RamiCard card) => ramiBackAssetOf(card);

/// Dos de la carte selon son jeu : jeu 0 bleu, jeu 1 rouge (défaut rouge).
/// Les jokers et une carte absente gardent le dos rouge.
String ramiBackAssetOf(rules.RamiCard? card) {
  if (card == null || card.isJoker) return ramiCardBackAsset;
  return card.id.endsWith('-0') ? ramiCardBackBlueAsset : ramiCardBackAsset;
}

/// Largeur de décodage (en pixels) d'une face affichée à [widthDp] dp : sa taille réelle à la
/// densité de l'écran (#1625). Une face décodée à 600 px pesait ~2 Mo ; à la taille affichée,
/// elle pèse le quart ou moins, et le cache d'images de Flutter (100 Mo) ne se vide plus.
int ramiCardDecodeWidth(BuildContext context, double widthDp) {
  return (widthDp * MediaQuery.devicePixelRatioOf(context)).ceil();
}

/// Libellé d'une valeur : As, Valet, Dame, Roi, ou le chiffre.
String ramiRankLabel(int rank) => switch (rank) {
      1 => 'A',
      11 => 'V',
      12 => 'D',
      13 => 'R',
      _ => '$rank',
    };

/// Symbole de chaque couleur (valeurs de Card.tsx).
String ramiSuitSymbol(rules.Suit suit) => switch (suit) {
      rules.Suit.deniers => '♦',
      rules.Suit.coupes => '♥',
      rules.Suit.epees => '♠',
      rules.Suit.batons => '♣',
    };

/// Nom anglais de la couleur, tel qu'il figure dans les fichiers CC0.
String _ramiSuitFileName(rules.Suit suit) => switch (suit) {
      rules.Suit.deniers => 'diamonds',
      rules.Suit.coupes => 'hearts',
      rules.Suit.epees => 'spades',
      rules.Suit.batons => 'clubs',
    };

/// Nom anglais de la valeur : ace, jack, queen, king, ou le chiffre.
String _ramiRankFileName(int rank) => switch (rank) {
      1 => 'ace',
      11 => 'jack',
      12 => 'queen',
      13 => 'king',
      _ => '$rank',
    };

/// Image d'une carte, par ex. assets/images/cards_rami/ace_of_spades.webp.
/// Les deux jokers ont chacun leur couleur : joker-0 noir, joker-1 rouge.
String ramiCardAsset(rules.RamiCard card) {
  if (card.isJoker) {
    final colour = card.id == 'joker-1' ? 'red' : 'black';
    return '$ramiCardsFolder/${colour}_joker.webp';
  }
  final suit = _ramiSuitFileName(card.suit!);
  return '$ramiCardsFolder/${_ramiRankFileName(card.rank)}_of_$suit.webp';
}

/// Chemins des 54 faces (52 cartes et 2 jokers) et des 2 dos du jeu Rami.
List<String> ramiCardAssets() => <String>[
      ramiCardBackAsset,
      ramiCardBackBlueAsset,
      '$ramiCardsFolder/black_joker.webp',
      '$ramiCardsFolder/red_joker.webp',
      for (final suit in rules.Suit.values)
        for (var rank = 1; rank <= 13; rank++)
          '$ramiCardsFolder/${_ramiRankFileName(rank)}_of_${_ramiSuitFileName(suit)}.webp',
    ];

/// Précharge les 54 faces et les 2 dos, à la même largeur de décodage que [RamiCardView] :
/// le premier coup adverse n'attend plus le décodage d'une image (#1056).
void precacheRamiCards(BuildContext context, double handWidthDp) {
  final width = ramiCardDecodeWidth(context, handWidthDp);
  for (final path in ramiCardAssets()) {
    final provider = ResizeImage(AssetImage(path), width: width);
    unawaited(precacheImage(provider, context).catchError((Object _) {}));
  }
}

/// Carte Rami : image du jeu CC0. Seul le coin haut-gauche est visible dans la main,
/// les cartes qui se chevauchent restent donc lisibles.
class RamiCardView extends StatelessWidget {
  const RamiCardView({
    super.key,
    required this.card,
    required this.width,
    this.selected = false,
  });

  final rules.RamiCard card;
  final double width;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final height = width * 1.4;
    final radius = BorderRadius.circular(width * 0.14);
    final semanticsLabel = card.isJoker
        ? Strings.jokerLabel
        : '${ramiRankLabel(card.rank)} ${ramiSuitSymbol(card.suit!)}';

    return Semantics(
      label: semanticsLabel,
      image: true,
      // La remontée d'une carte sélectionnée est faite par l'appelant (main), pour que la zone
      // de tap suive la carte affichée (#1248).
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          borderRadius: radius,
          border:
              selected ? Border.all(color: ComicPalette.gold, width: 4) : null,
          boxShadow: const [
            BoxShadow(color: Colors.black, offset: Offset(0, 2)),
          ],
        ),
        child: ClipRRect(
          borderRadius: radius,
          // Mise en évidence à l'intérieur de la carte : pas de halo qui déborde sur les voisines
          // (la carte sélectionnée ne passe pas au-dessus des autres).
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(
                ramiCardAsset(card),
                fit: BoxFit.fill,
                gaplessPlayback: true,
                cacheWidth: ramiCardDecodeWidth(context, width),
                excludeFromSemantics: true,
              ),
              if (selected) ColoredBox(color: const Color(0x33FFF4B0)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Dos d'une carte, pour la pioche.
class RamiBackView extends StatelessWidget {
  const RamiBackView({
    super.key,
    required this.width,
    this.asset = ramiCardBackAsset,
  });

  final double width;
  final String asset;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(width * 0.14);
    return Container(
      width: width,
      height: width * 1.4,
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: const [
          BoxShadow(color: Colors.black, offset: Offset(3, 3)),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Image.asset(
          asset,
          fit: BoxFit.fill,
          gaplessPlayback: true,
          cacheWidth: ramiCardDecodeWidth(context, width),
          excludeFromSemantics: true,
        ),
      ),
    );
  }
}
