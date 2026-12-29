import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/game/chkobba.dart';
import 'package:kahwetne/game/chkobba_trophies.dart';
import 'package:kahwetne/game/common.dart';

ChkobbaCard _card(Suit suit, int rank) =>
    ChkobbaCard(suit: suit, rank: rank, id: '${suit.name}-$rank');

Map<Player, List<ChkobbaCard>> _won(
  List<ChkobbaCard> player, [
  List<ChkobbaCard> opponent = const [],
]) =>
    {Player.player: player, Player.opponent: opponent};

// Issue #2296 : avancée des 4 trophées pendant la manche.
void main() {
  test('cartes : assuré à 21, proche à 20', () {
    final deck = chkobbaOrderedDeck();
    final near = trophyProgress(
      ChkobbaTrophy.cards,
      _won(deck.take(20).toList()),
    );
    expect(near.near, isTrue);
    expect(near.owner, isNull);
    final done = trophyProgress(
      ChkobbaTrophy.cards,
      _won(deck.take(21).toList()),
    );
    expect(done.owner, Player.player);
  });

  test('dinari : 6 cartes pour l’adversaire', () {
    final progress = trophyProgress(
      ChkobbaTrophy.deniers,
      _won(const [], [for (var r = 1; r <= 6; r++) _card(Suit.deniers, r)]),
    );
    expect(progress.opponent, 6);
    expect(progress.owner, Player.opponent);
  });

  test('bermila : trois 7, sinon les 6 départagent à 2 partout', () {
    final sevens = trophyProgress(
      ChkobbaTrophy.bermila,
      _won([
        _card(Suit.coupes, 7),
        _card(Suit.batons, 7),
        _card(Suit.epees, 7),
      ]),
    );
    expect(sevens.owner, Player.player);
    final sixes = trophyProgress(
      ChkobbaTrophy.bermila,
      _won(
        [_card(Suit.coupes, 7), _card(Suit.batons, 7), _card(Suit.coupes, 6)],
        [_card(Suit.epees, 7), _card(Suit.deniers, 7)],
      ),
    );
    expect(sixes.sixes, isTrue);
    expect(sixes.player, 1);
    expect(sixes.owner, isNull);
  });

  test('haya : au preneur du 7 de carreau, jamais « proche »', () {
    expect(trophyProgress(ChkobbaTrophy.haya, _won(const [])).near, isFalse);
    final taken = trophyProgress(
      ChkobbaTrophy.haya,
      _won([_card(Suit.deniers, 7)]),
    );
    expect(taken.owner, Player.player);
  });

  test('#2340 : compteur de chkobbas, jamais verrouillé', () {
    final p = trophyProgress(
      ChkobbaTrophy.chkobba,
      const {},
      chkobbas: {Player.player: 1, Player.opponent: 3},
    );
    expect((p.player, p.opponent, p.owner, p.draw), (1, 3, null, false));
  });

  test('#2340 : égalité quand tout est pris', () {
    const p = TrophyProgress(player: 5, opponent: 5, need: 6);
    expect(p.draw, isTrue);
  });
}
