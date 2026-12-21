import 'package:firebase_database/firebase_database.dart';

import 'move_sync.dart';

/// Clé d'un coup dans Realtime Database : son numéro sur 6 chiffres
/// (ordre lexicographique = ordre de jeu, comme dans firestore_move_store.dart).
String rtdbMoveKey(int index) => index.toString().padLeft(6, '0');

/// Chemin RTDB des coups d'une salle : moves/{code}/{index}.
String rtdbMovesPath(String roomCode) => 'moves/$roomCode';

/// Décode les coups lus en RTDB (clé → valeur).
/// - Ignore les entrées mal formées au lieu de faire échouer tout le flux.
/// - Garde les coups d'index supérieur ou égal à [from] (#1691), triés par index.
/// RTDB ne stocke pas les listes vides : un coup sans carte prise est relu sans
/// `tableIds`, on le remet à une liste vide avant décodage.
List<MoveRecord> decodeRtdbMoves(Map<Object?, Object?>? raw, int from) {
  if (raw == null) return const [];
  final moves = <MoveRecord>[];
  for (final value in raw.values) {
    if (value is! Map) continue;
    final json = Map<String, dynamic>.from(value);
    json['tableIds'] ??= <dynamic>[];
    try {
      final move = MoveRecord.fromJson(json);
      if (move.index >= from) moves.add(move);
    } on FormatException {
      continue;
    }
  }
  moves.sort((a, b) => a.index.compareTo(b.index));
  return moves;
}

/// Accès minimal à Realtime Database pour les coups. L'interface permet de tester
/// le store sans le vrai SDK (même principe que PresenceStore).
abstract interface class RtdbMoveDb {
  /// Écrit la valeur au chemin [path] (remplace l'existant).
  Future<void> set(String path, Map<String, dynamic> value);

  /// Vue complète du nœud [path] à chaque changement, filtrée sur les clés
  /// à partir de [startAtKey] si elle est donnée.
  Stream<Map<Object?, Object?>?> watch(String path, {String? startAtKey});
}

/// Implémentation réelle de [RtdbMoveDb] avec le SDK firebase_database.
class FirebaseRtdbMoveDb implements RtdbMoveDb {
  FirebaseRtdbMoveDb(this.database);

  final FirebaseDatabase database;

  @override
  Future<void> set(String path, Map<String, dynamic> value) {
    return database.ref(path).set(value);
  }

  @override
  Stream<Map<Object?, Object?>?> watch(String path, {String? startAtKey}) {
    Query query = database.ref(path).orderByKey();
    if (startAtKey != null) {
      query = query.startAt(startAtKey);
    }
    return query.onValue.map((event) {
      final value = event.snapshot.value;
      return value is Map ? Map<Object?, Object?>.from(value) : null;
    });
  }
}

/// Coups stockés dans Realtime Database sous moves/{code}/{index} (issue #2123).
/// Même contrat que FirestoreMoveStore : [MoveStore] pour écrire et écouter.
class RtdbMoveStore implements MoveStore {
  RtdbMoveStore({required this.db, required this.roomCode});

  final RtdbMoveDb db;
  final String roomCode;

  @override
  Future<void> append(MoveRecord move) {
    final path = '${rtdbMovesPath(roomCode)}/${rtdbMoveKey(move.index)}';
    return db.set(path, move.toJson());
  }

  @override
  Stream<List<MoveRecord>> watchMovesFrom(int index) {
    final raw = db.watch(
      rtdbMovesPath(roomCode),
      startAtKey: rtdbMoveKey(index),
    );
    return raw.map((data) => decodeRtdbMoves(data, index));
  }
}
