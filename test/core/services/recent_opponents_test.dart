// Adversaires récents : ordre, doublons, limite et survie au redémarrage (#1638).
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/services/recent_opponents_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _ana = RecentOpponent(id: 'uid-ana', name: 'Ana');
const _bilel = RecentOpponent(id: 'uid-bilel', name: 'Bilel');

void main() {
  group('pushRecent', () {
    test('met le dernier adversaire en tête', () {
      final list = pushRecent([_ana], _bilel);
      expect(list.map((r) => r.id), ['uid-bilel', 'uid-ana']);
    });

    test('un adversaire déjà connu remonte en tête, sans doublon', () {
      final list = pushRecent([_bilel, _ana], _ana);
      expect(list.map((r) => r.id), ['uid-ana', 'uid-bilel']);
    });

    test('garde au plus kRecentOpponentsMax entrées', () {
      var list = <RecentOpponent>[];
      for (var i = 0; i < kRecentOpponentsMax + 3; i++) {
        list = pushRecent(list, RecentOpponent(id: 'uid-$i', name: 'J$i'));
      }
      expect(list.length, kRecentOpponentsMax);
      expect(list.first.id, 'uid-${kRecentOpponentsMax + 2}');
    });
  });

  group('encodage', () {
    test('aller-retour sans perte', () {
      final decoded = decodeRecents(encodeRecents([_ana, _bilel]));
      expect(decoded.map((r) => r.name), ['Ana', 'Bilel']);
      expect(decoded.first.id, 'uid-ana');
    });

    test('une donnée illisible donne une liste vide', () {
      expect(decodeRecents('pas du json'), isEmpty);
      expect(decodeRecents(null), isEmpty);
    });

    test('les entrées incomplètes sont ignorées', () {
      final decoded = decodeRecents(
        '[{"id":"x"},{"id":"uid-ana","name":"Ana"}]',
      );
      expect(decoded.map((r) => r.id), ['uid-ana']);
    });
  });

  test('la liste survit au redémarrage (préférences relues)', () async {
    SharedPreferences.setMockInitialValues({});
    await rememberOpponent(_ana);
    await rememberOpponent(_bilel);

    // Nouvelle lecture, comme après un redémarrage de l'appli.
    final after = await loadRecentOpponents();
    expect(after.map((r) => r.name), ['Bilel', 'Ana']);
  });
}
