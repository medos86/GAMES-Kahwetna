import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/wallet/wallet_state.dart';

void main() {
  group('WalletState', () {
    test('document absent : solde zéro', () {
      expect(WalletState.fromMap(null), WalletState.empty);
    });

    test('lit balance, adsToday et lastAdDate', () {
      final s = WalletState.fromMap({
        'balance': 42,
        'adsToday': 3,
        'lastAdDate': '2026-12-16',
      });
      expect(s.balance, 42);
      expect(s.adsToday, 3);
      expect(s.lastAdDate, '2026-12-16');
    });

    test('valeur du cache : signalée comme hors connexion', () {
      final s = WalletState.fromMap(null, fromCache: true);
      expect(s.fromCache, isTrue);
      expect(WalletState.empty.fromCache, isFalse);
    });

    test('un compteur d\'un autre jour compte pour zéro', () {
      const s = WalletState(balance: 0, adsToday: 7, lastAdDate: '2026-12-15');
      expect(s.adsTodayOn('2026-12-16'), 0);
      expect(s.adsTodayOn('2026-12-15'), 7);
    });
  });

  group('parisDayKey', () {
    test('hiver : UTC+1', () {
      // 23:30 UTC le 16 décembre = 00:30 à Paris le 17.
      expect(parisDayKey(DateTime.utc(2026, 12, 16, 23, 30)), '2026-12-17');
    });

    test('été : UTC+2', () {
      // 22:30 UTC le 15 juillet = 00:30 à Paris le 16.
      expect(parisDayKey(DateTime.utc(2026, 7, 15, 22, 30)), '2026-07-16');
    });

    test('bascule d\'heure : dimanche 29 mars 2026, 01:00 UTC', () {
      expect(parisDayKey(DateTime.utc(2026, 3, 29, 0, 59)), '2026-03-29');
      expect(parisDayKey(DateTime.utc(2026, 3, 29, 1, 1)), '2026-03-29');
    });
  });
}
