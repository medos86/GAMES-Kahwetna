import 'package:cloud_firestore/cloud_firestore.dart';

/// Vrai quand Firestore répond depuis son cache, donc hors ligne (issue #1347).
/// Les métadonnées de changement sont demandées pour recevoir aussi les pertes de lien.
Stream<bool> cacheStateOf(Query<Map<String, dynamic>> query) {
  return query
      .snapshots(includeMetadataChanges: true)
      .map((snap) => snap.metadata.isFromCache);
}
