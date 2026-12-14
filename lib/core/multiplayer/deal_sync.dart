import 'dart:math';

import 'fair_deal.dart';

/// Donne équitable synchronisée dans la salle (issue #1345), sans serveur.
///
/// Chaque joueur écrit son engagement (hachage de sa graine), puis sa graine.
/// Chaque appareil rejoue tout avec [DealCeremony], qui refuse une graine
/// qui ne correspond pas à son engagement.

/// Ce que la salle contient pour un joueur.
class DealRecord {
  const DealRecord({this.commitment, this.seed});

  final String? commitment;
  final String? seed;
}

/// Lecture et écriture de la donne dans la salle (voir firestore_deal_store.dart).
abstract interface class DealStore {
  Future<void> putCommitment(String playerId, String commitment);

  Future<void> putSeed(String playerId, String seedHex);

  Future<Map<String, DealRecord>> readAll();

  /// Émet l'état courant à l'abonnement, puis à chaque écriture de la donne (#1690).
  Stream<void> get changes;
}

/// Rejoue les engagements et révélations lus dans la salle.
/// Renvoie la donne mélangée, ou null tant que tous n'ont pas révélé.
/// Lève [StateError] si une révélation est fausse ou arrive sans engagement.
List<T>? shuffleFromRecords<T>({
  required Iterable<String> playerIds,
  required Map<String, DealRecord> records,
  required List<T> deck,
}) {
  // Une graine sans engagement est refusée tout de suite, même avant la fin des engagements.
  for (final entry in records.entries) {
    if (entry.value.seed != null && entry.value.commitment == null) {
      throw StateError('révélation sans engagement pour ${entry.key}');
    }
  }
  final ceremony = DealCeremony(playerIds: playerIds);
  for (final entry in records.entries) {
    final commitment = entry.value.commitment;
    if (commitment != null) ceremony.commit(entry.key, commitment);
  }
  if (ceremony.phase == DealPhase.commit) return null;
  for (final entry in records.entries) {
    final seed = entry.value.seed;
    if (seed != null) ceremony.reveal(entry.key, seed);
  }
  if (ceremony.phase != DealPhase.done) return null;
  return ceremony.shuffleDeck(deck);
}

/// Côté joueur : envoie son engagement, puis révèle sa graine.
class DealSync {
  DealSync({required this.store, required this.myId});

  final DealStore store;
  final String myId;
  String? _seed;

  /// Engagement : seul le hachage part dans la salle, la graine reste ici.
  Future<void> commit({Random? random}) async {
    final seed = newSeedHex(random: random);
    _seed = seed;
    await store.putCommitment(myId, commitmentFor(myId, seed));
  }

  /// Révélation : impossible sans engagement préalable.
  Future<void> reveal() async {
    final seed = _seed;
    if (seed == null) {
      throw StateError('engagement absent : rien à révéler');
    }
    await store.putSeed(myId, seed);
  }

  /// La donne mélangée quand tous ont révélé, sinon null.
  Future<List<T>?> deck<T>({
    required List<String> playerIds,
    required List<T> cards,
  }) async {
    final records = await store.readAll();
    return shuffleFromRecords(
      playerIds: playerIds,
      records: records,
      deck: cards,
    );
  }
}
