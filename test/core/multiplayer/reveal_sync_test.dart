import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/move_sync.dart';
import 'package:kahwetne/core/multiplayer/reveal_sync.dart';
import 'package:kahwetne/features/chkobba/online/online_chkobba_controller.dart';
import 'package:kahwetne/game/chkobba.dart';
import 'package:kahwetne/game/common.dart';

/// Révélation en mémoire : un nouvel auditeur reçoit d'abord la valeur courante.
class _MemoryReveal implements RevealStore {
  RevealRecord? current;
  final StreamController<RevealRecord?> _controller =
      StreamController<RevealRecord?>.broadcast();

  @override
  Future<void> publish(RevealRecord? reveal) async {
    current = reveal;
    _controller.add(reveal);
  }

  /// Comme Firestore : chaque abonné reçoit d'abord la valeur courante, puis les suivantes.
  @override
  Stream<RevealRecord?> watchReveal() {
    StreamSubscription<RevealRecord?>? sub;
    late final StreamController<RevealRecord?> out;
    out = StreamController<RevealRecord?>(
      onListen: () {
        out.add(current);
        sub = _controller.stream.listen(out.add);
      },
      onCancel: () => sub?.cancel(),
    );
    return out.stream;
  }
}

/// Compte les écritures de révélation (#1691).
class _CountingReveal extends _MemoryReveal {
  int writes = 0;

  @override
  Future<void> publish(RevealRecord? reveal) {
    writes++;
    return super.publish(reveal);
  }
}

/// Coups en mémoire, pour construire un OnlineMatch sans Firebase.
class _NoMoves implements MoveStore {
  @override
  Future<void> append(MoveRecord move) async {}

  @override
  Stream<List<MoveRecord>> watchMovesFrom(int index) => const Stream.empty();
}

const _seats = {'alice': Player.player, 'bob': Player.opponent};

Future<void> _settle() async {
  for (var i = 0; i < 5; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  group('Révélation de la carte choisie (#1616)', () {
    test('JSON : aller-retour sans perte', () {
      const r = RevealRecord(index: 3, playerId: 'alice', cardId: 'epees-7');
      final back = RevealRecord.fromJson(r.toJson());
      expect(back.index, 3);
      expect(back.playerId, 'alice');
      expect(back.cardId, 'epees-7');
    });

    test('JSON mal formé : refusé', () {
      expect(
        () => RevealRecord.fromJson({
          'index': 'x',
          'playerId': 'a',
          'cardId': 'b',
        }),
        throwsFormatException,
      );
    });

    test('joueur dont c\'est le tour : la révélation est écrite', () async {
      final reveals = _MemoryReveal();
      final match = OnlineMatch(
        store: _NoMoves(),
        myUid: 'alice',
        seats: _seats,
        state: chkobbaDemoChoiceState(),
        reveals: reveals,
      );
      await match.reveal('epees-7');
      expect(reveals.current?.cardId, 'epees-7');
      expect(reveals.current?.playerId, 'alice');
      expect(reveals.current?.index, 0);
    });

    test('pas son tour : rien n\'est écrit', () async {
      final reveals = _MemoryReveal();
      final match = OnlineMatch(
        store: _NoMoves(),
        myUid: 'bob',
        seats: _seats,
        state: chkobbaDemoChoiceState(),
        reveals: reveals,
      );
      await match.reveal('epees-7');
      expect(reveals.current, isNull);
    });

    test('reveal(null) efface la révélation', () async {
      final reveals = _MemoryReveal();
      final match = OnlineMatch(
        store: _NoMoves(),
        myUid: 'alice',
        seats: _seats,
        state: chkobbaDemoChoiceState(),
        reveals: reveals,
      );
      await match.reveal('epees-7');
      await match.reveal(null);
      expect(reveals.current, isNull);
    });

    test('reveal(null) sans révélation préalable : aucune écriture (#1691)',
        () async {
      final reveals = _CountingReveal();
      final match = OnlineMatch(
        store: _NoMoves(),
        myUid: 'alice',
        seats: _seats,
        state: chkobbaDemoChoiceState(),
        reveals: reveals,
      );
      await match.reveal(null);
      expect(reveals.writes, 0);
      await match.reveal('epees-7');
      await match.reveal(null);
      expect(reveals.writes, 2);
    });

    test('sans RevealStore : ne fait rien et n\'écoute rien', () async {
      final match = OnlineMatch(
        store: _NoMoves(),
        myUid: 'alice',
        seats: _seats,
        state: chkobbaDemoChoiceState(),
      );
      await match.reveal('epees-7');
      expect(match.listenReveal((_) {}), isNull);
    });
  });

  group('Carte de l\'adversaire montrée dans sa main (#1616)', () {
    late _MemoryReveal reveals;
    late OnlineChkobbaController alice;
    late OnlineChkobbaController bob;

    OnlineChkobbaController controllerFor(String uid) =>
        OnlineChkobbaController(
          match: OnlineMatch(
            store: _NoMoves(),
            myUid: uid,
            seats: _seats,
            state: chkobbaDemoChoiceState(),
            reveals: reveals,
          ),
          targetScore: 11,
        );

    setUp(() {
      reveals = _MemoryReveal();
      alice = controllerFor('alice');
      bob = controllerFor('bob');
    });

    tearDown(() {
      alice.dispose();
      bob.dispose();
    });

    test('carte choisie non visible chez l\'autre joueur (#1842)', () async {
      alice.tapPlayerCard('epees-7');
      await _settle();
      expect(bob.revealedCardId, isNull);
    });

    test('la carte choisie n\'est pas montrée à son auteur', () async {
      alice.tapPlayerCard('epees-7');
      await _settle();
      expect(alice.revealedCardId, isNull);
    });

    test('après le coup, la carte montrée disparaît', () async {
      alice.tapPlayerCard('epees-7');
      await _settle();
      alice.commitPlayerMove('epees-7', null);
      await _settle();
      expect(bob.revealedCardId, isNull);
    });

    test('révélation périmée : ignorée', () async {
      await reveals.publish(
        const RevealRecord(index: 9, playerId: 'alice', cardId: 'epees-7'),
      );
      await _settle();
      expect(bob.revealedCardId, isNull);
    });
  });
}
