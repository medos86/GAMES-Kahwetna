import 'package:cloud_firestore/cloud_firestore.dart';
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

  test('réservation active : code distinct (#1965)', () {
    expect(isInvitePendingCode('already-exists'), isTrue);
    expect(isInvitePendingCode('failed-precondition'), isFalse);
    expect(isNotEnoughCoinsCode('already-exists'), isFalse);
  });

  group('notice pas assez de pièces (#1919)', () {
    test('type noCoins et horodatage serveur', () {
      final notice = buildNoCoinsNotice();
      expect(notice.keys, unorderedEquals(['type', 'at']));
      expect(notice['type'], kNoCoinsNoticeType);
      expect(notice['at'], isA<FieldValue>());
    });
  });
}
