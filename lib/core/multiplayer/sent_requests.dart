// Demandes d'ami envoyées par ce joueur, annulables par l'expéditeur.
//
// Chaque demande est un document friendRequests/{destinataire}/incoming/{expéditeur}.
// L'expéditeur ne peut pas lire ce document directement : on liste donc le groupe de
// collections « incoming » filtré sur fromUid (règle dédiée dans firestore.rules).
// Une seule requête : elle ne lit que les demandes en attente de cet expéditeur.

import 'package:cloud_firestore/cloud_firestore.dart';

// La lecture Firestore n'est pas testable sans Firebase : couverte par les tests de règles
// (émulateur) et par la logique pure ci-dessous.
// coverage:ignore-start
/// Flux en direct des destinataires des demandes envoyées par [uid].
Stream<List<String>> sentRequestsTo(FirebaseFirestore db, String uid) {
  return db
      .collectionGroup('incoming')
      .where('fromUid', isEqualTo: uid)
      .snapshots()
      .map((snap) => sentRecipients(snap.docs.map((d) => d.data()), uid));
}
// coverage:ignore-end

/// Destinataires des demandes envoyées par [uid], lus dans les données des documents.
List<String> sentRecipients(Iterable<Map<String, dynamic>> docs, String uid) {
  final recipients = <String>[];
  for (final data in docs) {
    final to = data['toUid'];
    if (data['fromUid'] == uid && to is String) recipients.add(to);
  }
  return recipients;
}
