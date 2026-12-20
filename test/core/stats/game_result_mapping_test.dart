import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/menu/menu_models.dart';
import 'package:kahwetne/core/stats/game_result_mapping.dart';
import 'package:kahwetne/game/coinche.dart';
import 'package:kahwetne/game/common.dart';
import 'package:kahwetne/game/ludo.dart';

final _at = DateTime.utc(2026, 12, 1);

void main() {
  chkobbaOnlineTests();
  difficultyNamesTest();
  test('Rami : victoire si l humain (place 0) gagne la partie', () {
    final r = ramiRecord(matchWinner: 0, scores: [120, 80], at: _at);
    expect(r.game, 'rami');
    expect(r.won, isTrue);
    expect(r.score, 120);
    final lose = ramiRecord(matchWinner: 1, scores: [40, 150], at: _at);
    expect(lose.won, isFalse);
    expect(lose.score, 40);
  });

  test('Coinche : victoire si l équipe Nous gagne', () {
    final win = coincheRecord(
      winner: Team.ns,
      scores: {Team.ns: 1010, Team.ew: 700},
      at: _at,
    );
    expect(win.game, 'coinche');
    expect(win.won, isTrue);
    expect(win.score, 1010);
    final lose = coincheRecord(
      winner: Team.ew,
      scores: {Team.ns: 500, Team.ew: 1010},
      at: _at,
    );
    expect(lose.won, isFalse);
  });

  test('Domino : victoire si Player.player gagne le match', () {
    final r = dominoRecord(
      matchWinner: Player.player,
      scores: {Player.player: 101, Player.opponent: 60},
      at: _at,
    );
    expect(r.game, 'domino');
    expect(r.won, isTrue);
    expect(r.score, 101);
  });

  test('Chkobba : défaite si l adversaire gagne', () {
    final r = chkobbaRecord(
      winner: Player.opponent,
      scores: {Player.player: 7, Player.opponent: 11},
      at: _at,
    );
    expect(r.game, 'chkobba');
    expect(r.won, isFalse);
    expect(r.score, 7);
  });

  test('Ludo : victoire si l humain termine premier', () {
    final win = ludoRecord(
      rankings: [LudoColor.red, LudoColor.green, LudoColor.blue],
      humans: [LudoColor.red],
      at: _at,
    );
    expect(win.game, 'ludo');
    expect(win.won, isTrue);
    expect(win.score, 3);
  });

  test('Ludo : défaite si le meilleur humain n est pas premier', () {
    final lose = ludoRecord(
      rankings: [LudoColor.green, LudoColor.red],
      humans: [LudoColor.red],
      at: _at,
    );
    expect(lose.won, isFalse);
    expect(lose.score, 1);
  });
}

void chkobbaOnlineTests() {
  test('Chkobba en ligne : mode online et un résultat par joueur', () {
    final r = chkobbaOnlineRecord(
      myUid: 'moi',
      seats: {'moi': Player.player, 'toi': Player.opponent},
      winner: Player.player,
      scores: {Player.player: 21, Player.opponent: 14},
      at: _at,
    );
    expect(r.mode, 'online');
    expect(r.isOnline, isTrue);
    expect(r.won, isTrue);
    expect(r.score, 21);
    final byId = {for (final p in r.players) p.player: p};
    expect(byId['toi']!.score, 14);
    expect(byId['toi']!.won, isFalse);
    expect(byId['toi']!.rank, 2);
    expect(byId['moi']!.rank, 1);
  });

  test('Chkobba en ligne : défaite de cet appareil', () {
    final r = chkobbaOnlineRecord(
      myUid: 'moi',
      seats: {'moi': Player.player, 'toi': Player.opponent},
      winner: Player.opponent,
      scores: {Player.player: 7, Player.opponent: 11},
      at: _at,
    );
    expect(r.won, isFalse);
    expect(r.score, 7);
  });
}

void difficultyNamesTest() {
  test('niveaux enregistrés = noms de Difficulty (filtre KPI)', () {
    expect(
      Difficulty.values.map((d) => d.name).toList(),
      ['facile', 'moyen', 'difficile'],
    );
    final r = ramiRecord(
      matchWinner: null,
      scores: const [0, 0],
      at: _at,
      difficulty: Difficulty.moyen.name,
    );
    expect(r.difficulty, 'moyen');
  });
}
