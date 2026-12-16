import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/update/update_policy.dart';

void main() {
  group('AppVersion.tryParse', () {
    test('lit majeure.mineure.patch et ignore le build', () {
      final v = AppVersion.tryParse('1.2.3+45');
      expect(v, const AppVersion(1, 2, 3));
    });

    test('complète les parties manquantes', () {
      expect(AppVersion.tryParse('2'), const AppVersion(2, 0, 0));
      expect(AppVersion.tryParse('2.1'), const AppVersion(2, 1, 0));
    });

    test('renvoie null si illisible', () {
      expect(AppVersion.tryParse(null), isNull);
      expect(AppVersion.tryParse(''), isNull);
      expect(AppVersion.tryParse('abc'), isNull);
      expect(AppVersion.tryParse('1.x.0'), isNull);
      expect(AppVersion.tryParse('1.2.3.4'), isNull);
      expect(AppVersion.tryParse('-1.0.0'), isNull);
    });

    test('compare numériquement, pas en texte', () {
      expect(
        AppVersion.tryParse('1.10.0')!.compareTo(AppVersion.tryParse('1.9.0')!),
        greaterThan(0),
      );
    });
  });

  group('decideUpdate', () {
    test('kill switch désactivé : jamais de mise à jour', () {
      expect(
        decideUpdate(installed: '1.0.0', latest: '9.0.0', enabled: false),
        UpdateKind.none,
      );
    });

    test('version installée à jour : rien', () {
      expect(
        decideUpdate(installed: '1.4.0', latest: '1.4.0', enabled: true),
        UpdateKind.none,
      );
    });

    test('version installée plus récente que la publiée : rien', () {
      expect(
        decideUpdate(installed: '1.5.0', latest: '1.4.0', enabled: true),
        UpdateKind.none,
      );
    });

    test('majeure plus récente : bloquant', () {
      expect(
        decideUpdate(installed: '1.9.9', latest: '2.0.0', enabled: true),
        UpdateKind.forced,
      );
    });

    test('mineure plus récente : non bloquant', () {
      expect(
        decideUpdate(installed: '1.0.0', latest: '1.1.0', enabled: true),
        UpdateKind.soft,
      );
    });

    test('patch plus récent : non bloquant', () {
      expect(
        decideUpdate(installed: '1.0.0', latest: '1.0.1', enabled: true),
        UpdateKind.soft,
      );
    });

    test('valeur distante absente ou invalide : jamais bloquant', () {
      expect(
        decideUpdate(installed: '1.0.0', latest: null, enabled: true),
        UpdateKind.none,
      );
      expect(
        decideUpdate(installed: '1.0.0', latest: '', enabled: true),
        UpdateKind.none,
      );
      expect(
        decideUpdate(installed: 'n/a', latest: '2.0.0', enabled: true),
        UpdateKind.none,
      );
    });
  });
}
