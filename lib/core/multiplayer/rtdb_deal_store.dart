import 'deal_sync.dart';
import 'firestore_deal_store.dart' show dealRecordFrom;
import 'round_ack_sync.dart';
import 'rtdb_move_store.dart';

/// Chemin RTDB de la donne d'une salle : deal/{code}/{uid} (issue #2123).
String rtdbDealPath(String roomCode) => 'deal/$roomCode';

/// Chemin RTDB des accords de fin de manche : acks/{code}/{manche}_{uid} (issue #2123).
String rtdbAcksPath(String roomCode) => 'acks/$roomCode';

/// Décode la donne lue en RTDB (uid → donnée). Un nœud absent donne une donne vide.
Map<String, DealRecord> decodeRtdbDeal(Object? raw) {
  if (raw is! Map) return {};
  final records = <String, DealRecord>{};
  for (final entry in raw.entries) {
    final uid = entry.key;
    final value = entry.value;
    if (uid is! String || value is! Map) continue;
    records[uid] = dealRecordFrom(Map<String, dynamic>.from(value));
  }
  return records;
}

/// Identifiants des joueurs qui ont accepté la manche [round] (#1844).
/// Les accords d'une autre manche et les entrées mal formées sont ignorés.
Set<String> decodeRtdbAcks(Object? raw, int round) {
  if (raw is! Map) return {};
  final players = <String>{};
  for (final value in raw.values) {
    if (value is! Map) continue;
    try {
      final ack = RoundAckRecord.fromJson(Map<String, dynamic>.from(value));
      if (ack.round == round) players.add(ack.playerId);
    } on FormatException {
      continue;
    }
  }
  return players;
}

/// Donne stockée dans Realtime Database sous deal/{code}/{uid}.
/// Même contrat que FirestoreDealStore : chaque joueur n'écrit que sa propre donnée.
class RtdbDealStore implements DealStore {
  RtdbDealStore({required this.db, required this.roomCode});

  final RtdbMoveDb db;
  final String roomCode;

  @override
  Future<void> putCommitment(String playerId, String commitment) {
    return db.update(
      '${rtdbDealPath(roomCode)}/$playerId',
      {'commitment': commitment},
    );
  }

  @override
  Future<void> putSeed(String playerId, String seedHex) {
    return db.update('${rtdbDealPath(roomCode)}/$playerId', {'seed': seedHex});
  }

  @override
  Stream<void> get changes => db.watchValue(rtdbDealPath(roomCode)).map((_) {});

  @override
  Future<Map<String, DealRecord>> readAll() async {
    final raw = await db.watchValue(rtdbDealPath(roomCode)).first;
    return decodeRtdbDeal(raw);
  }
}

/// Accords de fin de manche stockés dans Realtime Database sous acks/{code}/{manche}_{uid}.
/// Un accord est écrit une seule fois, par son auteur (règles de database.rules.json).
class RtdbRoundAckStore implements RoundAckStore {
  RtdbRoundAckStore({required this.db, required this.roomCode});

  final RtdbMoveDb db;
  final String roomCode;

  @override
  Future<void> publish(RoundAckRecord ack) {
    final path = '${rtdbAcksPath(roomCode)}/${ack.round}_${ack.playerId}';
    return db.set(path, ack.toJson());
  }

  @override
  Stream<Set<String>> watchAcks(int round) {
    return db
        .watchValue(rtdbAcksPath(roomCode))
        .map((raw) => decodeRtdbAcks(raw, round));
  }
}
