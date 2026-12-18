import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/firestore_room_gateway.dart';
import 'package:kahwetne/core/multiplayer/room_service.dart';

void main() {
  group('joinOutcomeFromWire', () {
    test('traduit chaque réponse de joinRoomPaid', () {
      expect(joinOutcomeFromWire('joined'), JoinOutcome.joined);
      expect(joinOutcomeFromWire('rejoined'), JoinOutcome.rejoined);
      expect(joinOutcomeFromWire('full'), JoinOutcome.full);
      expect(joinOutcomeFromWire('notFound'), JoinOutcome.notFound);
    });

    test('réponse inconnue ou absente : salle introuvable', () {
      expect(joinOutcomeFromWire(null), JoinOutcome.notFound);
      expect(joinOutcomeFromWire('bizarre'), JoinOutcome.notFound);
    });
  });

  test('seul le code failed-precondition signifie pas assez de pièces', () {
    expect(isNotEnoughCoinsCode('failed-precondition'), isTrue);
    expect(isNotEnoughCoinsCode('unauthenticated'), isFalse);
    expect(isNotEnoughCoinsCode('invalid-argument'), isFalse);
  });

  test('réservation déjà active : code distinct des pièces insuffisantes (#1965)', () {
    expect(isInvitePendingCode('already-exists'), isTrue);
    expect(isInvitePendingCode('failed-precondition'), isFalse);
    expect(isNotEnoughCoinsCode('already-exists'), isFalse);
  });
}
