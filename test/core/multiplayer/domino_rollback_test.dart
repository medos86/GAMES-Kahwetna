// Domino en ligne : un coup qui n'est pas parti est annulé (#2361).
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/domino_move_sync.dart';
import 'package:kahwetne/game/domino.dart';

class _BrokenStore implements DominoMoveStore {
  @override
  Future<void> append(DominoMoveRecord move) async =>
      throw StateError('hors ligne');

  @override
  Stream<List<DominoMoveRecord>> watchMovesFrom(int index) =>
      const Stream.empty();
}

void main() {
  test('envoi échoué : état et compteur inchangés', () async {
    var changes = 0;
    final start = dominoRoundFromDeck(dominoOrderedDeck(), targetScore: 50);
    final mover = start.turn.index == 0 ? 'alice' : 'bob';
    final match = DominoOnlineMatch(
      store: _BrokenStore(),
      myUid: mover,
      players: const ['alice', 'bob'],
      state: start,
    )..onChanged = () => changes++;
    // Première pierre jouable du joueur dont c'est le tour.
    Future<String?>? sent;
    for (final tile in start.hands[start.turn]!) {
      final move = playDomino(start, start.turn, tile.id, DominoSide.right);
      if (!identical(move, start)) {
        sent = match.play(tile.id, DominoSide.right);
        break;
      }
    }
    expect(sent, isNotNull);
    await expectLater(sent, throwsStateError);
    expect(match.applied, 0);
    expect(identical(match.roomState, start), isTrue);
    expect(changes, 2);
  });
}
