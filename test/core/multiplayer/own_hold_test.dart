// Réservation de pièces du joueur (issue #1917) : décisions pures sur le champ hold.
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/own_hold.dart';

void main() {
  final now = DateTime(2026, 12, 17, 9);

  test('une réservation appartient à la salle qu\'elle réserve', () {
    final wallet = {
      'balance': 30,
      'hold': {'roomId': 'ABCD', 'amount': 10},
    };
    expect(holdBelongsToRoom(wallet, 'ABCD'), isTrue);
    expect(holdBelongsToRoom(wallet, 'ZZZZ'), isFalse);
  });

  test('pas de réservation : rien à lever', () {
    expect(holdBelongsToRoom({'balance': 30}, 'ABCD'), isFalse);
    expect(holdBelongsToRoom(null, 'ABCD'), isFalse);
  });

  test('une réservation est active tant que son délai n\'est pas passé', () {
    final until = Timestamp.fromDate(now.add(const Duration(seconds: 30)));
    final wallet = {
      'hold': {'roomId': 'A', 'until': until},
    };
    expect(holdIsActive(wallet, now), isTrue);
  });

  test('une réservation expirée n\'est plus active', () {
    final until = Timestamp.fromDate(now.subtract(const Duration(seconds: 1)));
    final wallet = {
      'hold': {'roomId': 'A', 'until': until},
    };
    expect(holdIsActive(wallet, now), isFalse);
  });

  test('un hold sans délai valide n\'est pas actif', () {
    final malformed = {'hold': 'pas une map'};
    expect(holdIsActive(malformed, now), isFalse);
    expect(holdIsActive({'balance': 10}, now), isFalse);
  });
}
