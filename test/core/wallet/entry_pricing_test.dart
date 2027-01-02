// Tarifs client des parties en ligne : miroir de functions/pricing.js.
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/wallet/entry_pricing.dart';

void main() {
  test('Chkobba : 11 pts = 10 pièces, 21 pts = 20 pièces', () {
    expect(entrySeatCost('chkobba', 11), 10);
    expect(entrySeatCost('chkobba', 21), 20);
  });

  test('Domino : 50 pts = 10 pièces, 100 pts = 20 pièces', () {
    expect(entrySeatCost('domino', 50), 10);
    expect(entrySeatCost('domino', 100), 20);
  });

  test('Coinche et Rami : 10 pièces la courte, 20 la longue', () {
    expect(entryTargetsFor('coinche'), [1000, 2000]);
    expect(entrySeatCost('coinche', 2000), 20);
    expect(entryTargetsFor('rami'), [3, 5]);
    expect(entrySeatCost('rami', 3), 10);
    expect(entrySeatCost('rami', 5), 20);
  });

  test('objectifs proposés triés', () {
    expect(entryTargetsFor('chkobba'), [11, 21]);
    expect(entryTargetsFor('domino'), [50, 100]);
    expect(entryTargetsFor('ludo'), isEmpty);
  });

  test('l invitant qui paie tout débite deux parts', () {
    expect(entryPayerAmount('chkobba', 11, payAll: false), 10);
    expect(entryPayerAmount('chkobba', 11, payAll: true), 20);
    expect(entryPayerAmount('domino', 100, payAll: true), 40);
  });

  test('montant par défaut : je paie tout, 20', () {
    expect(entryDefaultPayerAmount('chkobba'), 20);
    expect(entryDefaultPayerAmount('domino'), 20);
  });

  test('jeu sans objectif : pas d erreur, tarif par défaut doublé', () {
    expect(entryDefaultPayerAmount('ludo'), 20);
  });
}
