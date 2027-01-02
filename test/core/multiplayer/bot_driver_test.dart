// Bots en ligne (#2363) : parties complètes à 2 humains et 2 bots, hôte absent.
import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/bot_driver.dart';
import 'package:kahwetne/core/multiplayer/coinche_online_rules.dart';
import 'package:kahwetne/core/multiplayer/game_sync.dart';
import 'package:kahwetne/core/multiplayer/move_envelope.dart';
import 'package:kahwetne/core/multiplayer/online_game_rules.dart';
import 'package:kahwetne/core/multiplayer/rami_online_rules.dart';
import 'package:kahwetne/core/multiplayer/table_config.dart';
import 'package:kahwetne/game/coinche.dart';
import 'package:kahwetne/game/common.dart';
import 'package:kahwetne/game/rami.dart';
import 'package:kahwetne/game/seeded_random.dart';

/// Salle en mémoire : un index ne s'écrit qu'une fois, comme les règles RTDB.
class _Room implements MoveEnvelopeStore {
  final Map<int, Map<String, dynamic>> moves = {};
  final StreamController<void> _changes = StreamController<void>.broadcast();

  @override
  Future<void> append(MoveEnvelope move) async {
    if (moves.containsKey(move.index)) throw StateError('écriture refusée');
    moves[move.index] = move.toJson();
    _changes.add(null);
  }

  @override
  Stream<List<MoveEnvelope>> watchMovesFrom(int index) {
    List<MoveEnvelope> later() => [
          for (final e in moves.entries)
            if (e.key >= index) MoveEnvelope.fromJson(e.value),
        ];
    late StreamController<List<MoveEnvelope>> out;
    StreamSubscription<void>? sub;
    out = StreamController<List<MoveEnvelope>>(
      onListen: () {
        out.add(later());
        sub = _changes.stream.listen((_) => out.add(later()));
      },
      onCancel: () => sub?.cancel(),
    );
    return out.stream;
  }
}

/// Appareil d'un joueur : les humains du test jouent avec l'IA, comme un bot.
class _Device<S> {
  _Device(this.room, this.rules, S initial, this.uid, List<String?> players) {
    sync = GameSync<S>(
      rules: rules,
      store: room,
      players: players,
      myUid: uid,
      initial: initial,
      hostId: 'a',
    );
    driver = BotDriver<S>(sync: sync, rules: rules, seed: 11);
    sync.addListener(_follow);
    sync.start();
    driver.poke();
    _follow();
  }

  final _Room room;
  final BotGameRules<S> rules;
  final String uid;
  late final GameSync<S> sync;
  late final BotDriver<S> driver;
  bool _pending = false;

  void _follow() {
    if (_pending) return;
    _pending = true;
    Timer(const Duration(milliseconds: 100), () async {
      _pending = false;
      if (rules.isWaiting(sync.state)) return sync.resume();
      final seat = rules.turnOf(sync.state);
      if (seat == null || seat != sync.mySeat) return;
      final moves = rules.botMoves(
        sync.state,
        level: AiLevel.moyen,
        random: seededRandom(5, [sync.applied]),
      );
      for (final move in moves) {
        if (rules.turnOf(sync.state) != seat) break;
        await sync.play(move.kind, payload: move.payload);
      }
      _follow();
    });
  }

  void leave() {
    driver.dispose();
    sync.stop();
  }
}

const _players = ['a', null, 'b', null];

/// Fait avancer le temps jusqu'à la fin de la partie, ou [hours] heures.
void _runToEnd(FakeAsync time, bool Function() over, {int hours = 6}) {
  for (var i = 0; i < hours * 360 && !over(); i++) {
    time.elapse(const Duration(seconds: 10));
  }
}

void main() {
  test('Coinche : 2 humains et 2 bots finissent avec le même état', () {
    fakeAsync((time) {
      final room = _Room();
      const rules = CoincheOnlineRules();
      final devices = [
        for (final uid in ['a', 'b'])
          _Device<CoincheGame>(
            room,
            rules,
            CoincheGame.start(11, target: 500),
            uid,
            _players,
          ),
      ];
      _runToEnd(time, () => devices.every((d) => rules.isOver(d.sync.state)));

      final first = devices.first.sync.state;
      expect(first.match.winner, isNotNull);
      for (final device in devices) {
        expect(device.sync.state.match.toJson(), first.match.toJson());
        expect(device.sync.state.round.toJson(), first.round.toJson());
        expect(device.sync.applied, room.moves.length);
      }
      // Les coups des bots sont marqués et écrits par l'hôte.
      final bots = room.moves.values.where((m) => (m['seat'] as int).isOdd);
      expect(bots, isNotEmpty);
      expect(bots.every((m) => m['playerId'] == 'a'), isTrue);
      for (final device in devices) {
        device.leave();
      }
    });
  });

  test('Rami : 2 humains et 2 bots finissent avec le même état', () {
    fakeAsync((time) {
      final room = _Room();
      const rules = RamiOnlineRules(11);
      final devices = [
        for (final uid in ['a', 'b'])
          _Device<RamiState>(
            room,
            rules,
            newSeededMatch(11, rounds: 3),
            uid,
            _players,
          ),
      ];
      _runToEnd(time, () => devices.every((d) => rules.isOver(d.sync.state)));

      final first = devices.first.sync.state;
      expect(first.matchWinner, isNotNull);
      for (final device in devices) {
        expect(device.sync.state.toJson(), first.toJson());
      }
      for (final device in devices) {
        device.leave();
      }
    });
  });

  test('hôte absent : un autre joueur fait jouer les bots', () {
    fakeAsync((time) {
      final room = _Room();
      const rules = CoincheOnlineRules();
      // L'hôte « a » n'ouvre jamais l'app ; le siège 0 (bot) parle en premier.
      const players = [null, 'a', null, 'b'];
      final guest = _Device<CoincheGame>(
        room,
        rules,
        CoincheGame.start(11),
        'b',
        players,
      );
      expect(guest.driver.rank, 1);
      final first = rules.turnOf(guest.sync.state)!;
      expect(players[first], isNull, reason: 'un bot doit commencer');

      time.elapse(const Duration(seconds: 8));
      expect(room.moves, isEmpty);
      time.elapse(const Duration(seconds: 2));
      expect(room.moves[0]!['playerId'], 'b');
      guest.leave();
    });
  });

  test('un coup reçu mal formé ou de table est refusé', () {
    const rules = CoincheOnlineRules();
    final game = CoincheGame.start(1);
    for (final move in const [
      MoveEnvelope(index: 0, playerId: 'a', seat: 0, kind: 'deal'),
      MoveEnvelope(index: 0, playerId: 'a', seat: 0, kind: 'collect'),
      MoveEnvelope(
        index: 0,
        playerId: 'a',
        seat: 0,
        kind: 'bid',
        payload: {'bid': 'x'},
      ),
    ]) {
      expect(rules.validate(game, move), 'coup mal formé');
    }
    const pose = MoveEnvelope(
      index: 0,
      playerId: 'a',
      seat: 0,
      kind: 'pose',
      payload: {
        'cards': [1],
      },
    );
    expect(
      const RamiOnlineRules(1).validate(newSeededMatch(1), pose),
      'coup mal formé',
    );
  });

  test('réglages de table : aller-retour et refus', () {
    final config = OnlineTableConfig(
      gameId: 'rami',
      seed: 9,
      players: const ['a', null, 'b'],
      hostId: 'a',
      botLevel: AiLevel.difficile,
      rounds: 5,
    );
    final back = OnlineTableConfig.fromJson(config.toJson());
    expect(back.players, ['a', null, 'b']);
    expect(back.botLevel, AiLevel.difficile);
    expect(back.rounds, 5);
    for (final bad in [
      {...config.toJson(), 'game': 'chess'},
      {...config.toJson(), 'hostId': 'z'},
      {...config.toJson(), 'botLevel': 'x'},
      {...config.toJson(), 'seed': -1},
    ]) {
      expect(() => OnlineTableConfig.fromJson(bad), throwsFormatException);
    }
  });
}
