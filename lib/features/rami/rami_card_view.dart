import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../game/rami.dart' as rules;
import '../../core/strings.dart';

/// Dossier des images du jeu Rami (CC0, voir ATTRIBUTIONS.md). Distinct de cards_cartoon (Chkobba).
const String ramiCardsFolder = 'assets/images/cards_rami';

/// Dos de carte utilisé pour la pioche et la main adverse.
const String ramiCardBackAsset = '$ramiCardsFolder/card_back_red.webp';

/// Dos bleu : le premier jeu de 52 cartes (#372).
const String ramiCardBackBlueAsset = '$ramiCardsFolder/card_back_blue.webp';

/// Dos de la pioche : toujours le même dos (#1219). Avant, il suivait la carte du dessus :
/// le dos changeait à chaque pioche (bleu puis rouge), ce qui donnait l'impression d'un mélange.
String ramiStockBackAsset(List<rules.RamiCard> stock) => ramiCardBackAsset;

/// Dos de la carte selon son jeu : jeu 0 bleu, jeu 1 rouge (défaut rouge).
/// Les jokers et une carte absente gardent le dos rouge.
String ramiBackAssetOf(rules.RamiCard? card) {
  if (card == null || card.isJoker) return ramiCardBackAsset;
  return card.id.endsWith('-0') ? ramiCardBackBlueAsset : ramiCardBackAsset;
}

/// Largeur de décodage des PNG (1500 px d'origine) : suffisant pour l'affichage, sans gonfler la mémoire.
const int _ramiCacheWidth = 600;

/// Libellé d'une valeur : As, Valet, Dame, Roi, ou le chiffre.
String ramiRankLabel(int rank) => switch (rank) {
      1 => 'A',
      11 => 'V',
      12 => 'D',
      13 => 'R',
      _ => '$rank',
    };

/// Symbole de chaque couleur (valeurs de Card.tsx).
String ramiSuitSymbol(rules.RamiSuit suit) => switch (suit) {
      rules.RamiSuit.deniers => '♦',
      rules.RamiSuit.coupes => '♥',
      rules.RamiSuit.epees => '♠',
      rules.RamiSuit.batons => '♣',
    };

/// Nom anglais de la couleur, tel qu'il figure dans les fichiers CC0.
String _ramiSuitFileName(rules.RamiSuit suit) => switch (suit) {
      rules.RamiSuit.deniers => 'diamonds',
      rules.RamiSuit.coupes => 'hearts',
      rules.RamiSuit.epees => 'spades',
      rules.RamiSuit.batons => 'clubs',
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
      for (final suit in rules.RamiSuit.values)
        for (var rank = 1; rank <= 13; rank++)
          '$ramiCardsFolder/${_ramiRankFileName(rank)}_of_${_ramiSuitFileName(suit)}.webp',
    ];

/// Précharge les 54 faces et les 2 dos, à la même largeur de décodage que [RamiCardView] :
/// le premier coup adverse n'attend plus le décodage d'une image (#1056).
void precacheRamiCards(BuildContext context) {
  for (final path in ramiCardAssets()) {
    final provider = ResizeImage(AssetImage(path), width: _ramiCacheWidth);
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
      child: Transform.translate(
        offset: Offset(0, selected ? -width * 0.25 : 0),
        child: Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            borderRadius: radius,
            border: selected
                ? Border.all(color: const Color(0xFFFFE16B), width: 3)
                : null,
            boxShadow: const [
              BoxShadow(color: Colors.black, offset: Offset(0, 2)),
            ],
          ),
          child: ClipRRect(
            borderRadius: radius,
            child: Image.asset(
              ramiCardAsset(card),
              fit: BoxFit.fill,
              gaplessPlayback: true,
              cacheWidth: _ramiCacheWidth,
              excludeFromSemantics: true,
            ),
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
          cacheWidth: _ramiCacheWidth,
          excludeFromSemantics: true,
        ),
      ),
    );
  }
}
