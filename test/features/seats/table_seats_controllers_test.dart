// Contrôleurs vus depuis chaque siège et reprise d'anciennes sauvegardes (#2360).
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/menu/menu_models.dart';
import 'package:kahwetne/core/services/saved_game_store.dart';
import 'package:kahwetne/features/coinche/coinche_controller.dart';
import 'package:kahwetne/features/coinche/coinche_seats.dart';
import 'package:kahwetne/features/rami/rami_controller.dart';
import 'package:kahwetne/game/coinche.dart';
import 'package:kahwetne/game/rami.dart' as rules;
import 'package:kahwetne/game/table_seats.dart';

class _Store implements SavedGameStore {
  _Store(this.saved);

  Map<String, dynamic>? saved;

  @override
  Future<Map<String, dynamic>?> load(String game) async => saved;

  @override
  Future<void> save(String game, Map<String, dynamic> json) async =>
      saved = json;

  @override
  Future<void> clear(String game) async => saved = null;
}

CoincheController _coinche(TableSeats seats, {SavedGameStore? store}) =>
    CoincheController(
      target: 1000,
      difficulty: Difficulty.moyen,
      random: () => 0.5,
      seats: seats,
      store: store,
    );

RamiController _rami(TableSeats seats, {SavedGameStore? store}) =>
    RamiController(
      targetScore: 100,
      difficulty: rules.AiLevel.facile,
      random: () => 0.37,
      seats: seats,
      store: store,
    );

void main() {
  test('Coinche : chaque siège voit sa main', () {
    for (var local = 0; local < 4; local++) {
      final c = _coinche(TableSeats.online(local: local));
      expect(
        c.hand.map((card) => card.id).toSet(),
        c.round.hands[Seat.values[local]]!.map((card) => card.id).toSet(),
      );
      // Le sud parle en premier : c'est mon tour seulement si je suis au sud.
      expect(c.isBiddingTurn, local == 0);
      c.dispose();
    }
  });

  test('Coinche : un bot joue au sud quand je suis ailleurs', () {
    fakeAsync((async) {
      final c = _coinche(TableSeats.online(local: 2));
      async.elapse(const Duration(milliseconds: 900));
      expect(c.round.calls.containsKey(Seat.south), isTrue);
      c.dispose();
    });
  });

  test('Coinche : le tour d\'un humain distant n\'est pas joué à sa place', () {
    fakeAsync((async) {
      final c = _coinche(TableSeats.online(local: 2, humans: {0}));
      async.elapse(const Duration(seconds: 30));
      expect(c.round.turn, Seat.south);
      expect(c.round.calls, isEmpty);
      c.dispose();
    });
  });

  test('Coinche : on ne contre que l\'équipe adverse', () {
    fakeAsync((async) {
      final south = _coinche(TableSeats.online(local: 0, humans: {1, 2, 3}));
      south.callBid(const ValueBid(100, Suit.coupes));
      // Ouest reprend la même donne : l'annonce vient de l'équipe adverse.
      final west = _coinche(
        TableSeats.online(local: 1, humans: {0, 2, 3}),
        store: _Store(south.snapshot()),
      );
      west.restore();
      async.flushMicrotasks();
      west.resume();
      expect(west.canContre, isTrue);
      expect(south.canContre, isFalse);
      south.dispose();
      west.dispose();
    });
  });

  test('Rami : chaque siège voit sa main et son tour', () {
    for (var local = 0; local < 4; local++) {
      final c = _rami(TableSeats.online(local: local));
      expect(c.hand, c.game.hands[local]);
      expect(c.myTurn, local == 0);
      c.dispose();
    }
  });

  test('Rami : bot au siège 0, humain distant jamais joué', () {
    fakeAsync((async) {
      final bot = _rami(TableSeats.online(local: 1));
      final start = bot.game;
      async.elapse(ramiAiDelay);
      expect(identical(bot.game, start), isFalse);
      bot.dispose();

      final remote = _rami(TableSeats.online(local: 1, humans: {0}));
      final waiting = remote.game;
      async.elapse(const Duration(seconds: 30));
      expect(identical(remote.game, waiting), isTrue);
      remote.dispose();
    });
  });

  test('Rami : une ancienne sauvegarde se reprend au siège 0', () async {
    final probe = _rami(TableSeats.solo);
    final old = probe.snapshot()!
      ..remove('lastOpening')
      ..remove('firstTour')
      ..remove('openings')
      ..remove('recycles')
      ..remove('turnMeldIds')
      ..remove('turnOpenMin')
      ..remove('turnFrozen')
      ..remove('hiddenJokers')
      ..remove('roundHistory');
    probe.dispose();
    final c = _rami(TableSeats.solo, store: _Store(old));
    await c.restore();
    c.resume();
    expect(c.me, 0);
    expect(c.myTurn, isTrue);
    expect(c.hand, hasLength(14));
    c.dispose();
  });

  test('Coinche : une sauvegarde sans avatars se reprend au sud', () async {
    final probe = _coinche(TableSeats.solo);
    final old = probe.snapshot()!;
    probe.dispose();
    expect(old.containsKey('avatars'), isFalse);
    final c = _coinche(TableSeats.solo, store: _Store(old));
    await c.restore();
    c.resume();
    expect(c.seats.me, Seat.south);
    expect(c.isBiddingTurn, isTrue);
    c.dispose();
  });

  test('avatars : le mien reste à mon siège', () {
    final c = _coinche(TableSeats.online(local: 2));
    c.seatAvatars(['moi', 'gauche', 'haut', 'droite']);
    expect(c.avatarIds, ['haut', 'droite', 'moi', 'gauche']);
    c.seatAvatars(['nouveau', 'x', 'y', 'z']);
    expect(c.avatarIds, ['haut', 'droite', 'nouveau', 'gauche']);
    c.dispose();
  });
}
