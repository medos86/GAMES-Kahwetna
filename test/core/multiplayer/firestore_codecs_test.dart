import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/firestore_deal_store.dart';
import 'package:kahwetne/core/multiplayer/firestore_move_store.dart';

/// Conversions Firestore des magasins en ligne (#1493), sans émulateur :
/// identifiant des coups et lecture des donnes.
void main() {
  group('moveDocId', () {
    test('numéro sur 6 chiffres', () {
      expect(moveDocId(0), '000000');
      expect(moveDocId(42), '000042');
      expect(moveDocId(123456), '123456');
    });

    test("l'ordre lexicographique suit l'ordre de jeu", () {
      final ids = [for (var i = 0; i < 30; i++) moveDocId(i)];
      final sorted = [...ids]..sort();
      expect(sorted, ids);
    });
  });

  group('dealRecordFrom', () {
    test('champs absents : rien engagé ni révélé', () {
      final record = dealRecordFrom(const {});
      expect(record.commitment, isNull);
      expect(record.seed, isNull);
    });

    test('engagement seul, puis révélation', () {
      final committed = dealRecordFrom(const {'commitment': 'ab12'});
      expect(committed.commitment, 'ab12');
      expect(committed.seed, isNull);

      final revealed = dealRecordFrom(
        const {'commitment': 'ab12', 'seed': 'ff'},
      );
      expect(revealed.seed, 'ff');
    });

    test('un champ de mauvais type est refusé', () {
      expect(
        () => dealRecordFrom(const {'seed': 3}),
        throwsA(isA<TypeError>()),
      );
    });
  });
}
