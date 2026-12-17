// Demandes envoyées (annulation par l'expéditeur) : lecture pure des documents.
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/sent_requests.dart';

void main() {
  test('ne garde que les demandes envoyées par ce joueur', () {
    final docs = [
      {'fromUid': 'alice', 'toUid': 'bob'},
      {'fromUid': 'carol', 'toUid': 'bob'},
      {'fromUid': 'alice', 'toUid': 'dan'},
    ];
    expect(sentRecipients(docs, 'alice'), ['bob', 'dan']);
  });

  test('ignore un document sans destinataire lisible', () {
    final docs = [
      {'fromUid': 'alice'},
      {'fromUid': 'alice', 'toUid': 42},
      {'fromUid': 'alice', 'toUid': 'bob'},
    ];
    expect(sentRecipients(docs, 'alice'), ['bob']);
  });

  test('aucune demande envoyée : liste vide', () {
    final docs = [
      {'fromUid': 'carol', 'toUid': 'bob'},
    ];
    expect(sentRecipients(docs, 'alice'), isEmpty);
  });

  test('aucun document : liste vide', () {
    expect(sentRecipients(const [], 'alice'), isEmpty);
  });
}
