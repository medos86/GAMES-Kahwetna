// Tests de l'historique des pièces (issue #1934).
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/wallet/wallet_ledger.dart';
import 'package:kahwetne/core/wallet/wallet_state.dart';

void main() {
  test('une pub vue se lit comme un gain de type ad', () {
    final e = WalletLedgerEntry.fromMap({
      'type': 'ad',
      'amount': 30,
      'balance': 60,
      'createdAt': 1000,
    });
    expect(e.type, WalletLedgerType.ad);
    expect(e.amount, 30);
    expect(e.isGain, isTrue);
    expect(e.balance, 60);
    expect(e.createdAt, 1000);
    expect(e.roomId, isNull);
  });

  test('une entrée en partie se lit comme une dépense avec sa salle', () {
    final e = WalletLedgerEntry.fromMap({
      'type': 'entry',
      'amount': -10,
      'balance': 20,
      'createdAt': 2000,
      'roomId': 'ABC123',
    });
    expect(e.type, WalletLedgerType.entry);
    expect(e.amount, -10);
    expect(e.isGain, isFalse);
    expect(e.roomId, 'ABC123');
  });

  test('un type inconnu ne casse pas la lecture', () {
    final e = WalletLedgerEntry.fromMap({'type': 'futur', 'amount': 5});
    expect(e.type, WalletLedgerType.other);
    expect(e.amount, 5);
    expect(e.balance, 0);
    expect(e.createdAt, 0);
  });

  test('deux lignes identiques sont égales', () {
    final data = {'type': 'ad', 'amount': 30, 'balance': 30, 'createdAt': 1};
    final a = WalletLedgerEntry.fromMap(data);
    final b = WalletLedgerEntry.fromMap(data);
    expect(a, equals(b));
  });

  test('deux lignes différentes ne sont pas égales', () {
    final a = WalletLedgerEntry.fromMap(
      {'type': 'ad', 'amount': 30, 'balance': 30, 'createdAt': 1},
    );
    final b = WalletLedgerEntry.fromMap(
      {'type': 'ad', 'amount': 30, 'balance': 60, 'createdAt': 1},
    );
    expect(a == b, isFalse);
    expect({a, b}.length, 2);
  });

  test('la limite de pubs par jour est de 15 (issue #1934)', () {
    expect(kDailyAdLimit, 15);
    expect(kLedgerPageSize, 30);
  });
}
