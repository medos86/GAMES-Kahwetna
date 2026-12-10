import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/game/chkobba.dart';

/// Passe par une vraie chaîne JSON, comme une sauvegarde ou un message réseau.
Map<String, dynamic> _viaJsonString(Map<String, dynamic> json) =>
    jsonDecode(jsonEncode(json)) as Map<String, dynamic>;

void main() {
  group('Chkobba : état partiel ou invalide refusé (#1344)', () {
    late Map<String, dynamic> valid;

    setUp(() {
      valid = _viaJsonString(
        newMatch(random: math.Random(7).nextDouble).toJson(),
      );
    });

    test('un état complet est accepté', () {
      expect(
        () => ChkobbaState.fromJson(_viaJsonString(valid)),
        returnsNormally,
      );
    });

    test('une clé absente (ici la main) est refusée', () {
      final partial = _viaJsonString(valid)..remove('hands');
      expect(() => ChkobbaState.fromJson(partial), throwsA(anything));
    });

    test('une clé de table absente est refusée', () {
      final partial = _viaJsonString(valid)..remove('table');
      expect(() => ChkobbaState.fromJson(partial), throwsA(anything));
    });

    test('un joueur inconnu dans le tour est refusé', () {
      final bad = _viaJsonString(valid)..['turn'] = 'inconnu';
      expect(() => ChkobbaState.fromJson(bad), throwsA(anything));
    });

    test('une couleur de carte inconnue est refusée', () {
      final bad = _viaJsonString(valid);
      final hands = bad['hands'] as Map<String, dynamic>;
      final mine = (hands['player'] as List<dynamic>).toList();
      if (mine.isEmpty) return;
      mine[0] = {'suit': 'coeurs', 'rank': 1, 'id': 'coeurs-1'};
      hands['player'] = mine;
      expect(() => ChkobbaState.fromJson(bad), throwsA(anything));
    });
  });
}
