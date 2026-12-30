import 'package:firebase_database/firebase_database.dart';

import 'domino_move_sync.dart';
import 'move_envelope.dart';
import 'move_sync.dart';
import 'reveal_sync.dart';

/// Coups de Chkobba en ligne sur Realtime Database (issue #2123).
/// Désactivé par défaut : activer avec --dart-define=RTDB_CHKOBBA_MOVES=true.
const bool kRtdbChkobbaMoves = bool.fromEnvironment('RTDB_CHKOBBA_MOVES');

/// Active les coups de Domino en ligne sur Realtime Database (issue #2123).
/// Désactivé par défaut : --dart-define=RTDB_DOMINO_MOVES=true.
const bool kRtdbDominoMoves = bool.fromEnvironment('RTDB_DOMINO_MOVES');

/// Clé d'un coup dans Realtime Database : son numéro sur 6 chiffres
/// (ordre lexicographique = ordre de jeu, comme dans firestore_move_store.dart).
String rtdbMoveKey(int index) => index.toString().padLeft(6, '0');

/// Chemin RTDB des coups d'une salle : moves/{code}/{index}.
String rtdbMovesPath(String roomCode) => 'moves/$roomCode';

/// Chemin RTDB des coups de Domino d'une salle : domino_moves/{code}/{index}.
String rtdbDominoMovesPath(String roomCode) => 'domino_moves/$roomCode';

/// Chemin RTDB des coups au format commun (#2361) : game_moves/{code}/{index}.
String rtdbGameMovesPath(String roomCode) => 'game_moves/$roomCode';

/// Chemin RTDB de la révélation courante d'une salle : reveal/{code}.
String rtdbRevealPath(String roomCode) => 'reveal/$roomCode';

/// Décode des enfants RTDB (clé → valeur) en enregistrements.
/// - Ignore les entrées mal formées au lieu de faire échouer tout le flux.
/// - Garde les enregistrements d'index supérieur ou égal à [from] (#1691), triés par index.
/// [normalize] corrige la donnée avant décodage (ex. listes vides absentes en RTDB).
List<T> _decodeChildren<T>(
  Map<Object?, Object?>? raw,
  int from,
  T Function(Map<String, dynamic>) fromJson,
  int Function(T) indexOf, {
  Map<String, dynamic> Function(Map<String, dynamic>)? normalize,
}) {
  if (raw == null) return <T>[];
  final records = <T>[];
  for (final value in raw.values) {
    if (value is! Map) continue;
    var json = Map<String, dynamic>.from(value);
    if (normalize != null) json = normalize(json);
    try {
      final record = fromJson(json);
      if (indexOf(record) >= from) records.add(record);
    } on FormatException {
      continue;
    }
  }
  records.sort((a, b) => indexOf(a).compareTo(indexOf(b)));
  return records;
}

/// Décode les coups de Chkobba lus en RTDB.
/// RTDB ne stocke pas les listes vides : un coup sans carte prise est relu sans
/// `tableIds`, on le remet à une liste vide avant décodage.
List<MoveRecord> decodeRtdbMoves(Map<Object?, Object?>? raw, int from) {
  return _decodeChildren<MoveRecord>(
    raw,
    from,
    MoveRecord.fromJson,
    (move) => move.index,
    normalize: (json) {
      json['tableIds'] ??= <dynamic>[];
      return json;
    },
  );
}

/// Décode les coups de Domino lus en RTDB. Les champs absents (tuile, côté) sont
/// déjà omis à l'écriture, donc aucune normalisation n'est nécessaire.
List<DominoMoveRecord> decodeRtdbDominoMoves(
  Map<Object?, Object?>? raw,
  int from,
) {
  return _decodeChildren<DominoMoveRecord>(
    raw,
    from,
    DominoMoveRecord.fromJson,
    (move) => move.index,
  );
}

/// Décode la révélation lue en RTDB. Null si absente ou mal formée.
RevealRecord? decodeRtdbReveal(Object? raw) {
  if (raw is! Map) return null;
  try {
    return RevealRecord.fromJson(Map<String, dynamic>.from(raw));
  } on FormatException {
    return null;
  }
}

/// Accès minimal à Realtime Database pour les coups. L'interface permet de tester
/// le store sans le vrai SDK (même principe que PresenceStore).
abstract interface class RtdbMoveDb {
  /// Écrit la valeur au chemin [path] (remplace l'existant).
  Future<void> set(String path, Map<String, dynamic> value);

  /// Met à jour les champs donnés au chemin [path], sans effacer les autres.
  Future<void> update(String path, Map<String, dynamic> value);

  /// Supprime le nœud [path].
  Future<void> remove(String path);

  /// Enfants du nœud [path] à chaque changement, à partir de la clé [startAtKey] si donnée.
  Stream<Map<Object?, Object?>?> watchChildren(
    String path, {
    String? startAtKey,
  });

  /// Valeur brute du nœud [path] à chaque changement (null si absent).
  Stream<Object?> watchValue(String path);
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
  Future<void> update(String path, Map<String, dynamic> value) {
    return database.ref(path).update(value);
  }

  @override
  Future<void> remove(String path) {
    return database.ref(path).remove();
  }

  @override
  Stream<Map<Object?, Object?>?> watchChildren(
    String path, {
    String? startAtKey,
  }) {
    Query query = database.ref(path).orderByKey();
    if (startAtKey != null) {
      query = query.startAt(startAtKey);
    }
    return query.onValue.map((event) {
      final value = event.snapshot.value;
      return value is Map ? Map<Object?, Object?>.from(value) : null;
    });
  }

  @override
  Stream<Object?> watchValue(String path) {
    return database.ref(path).onValue.map((event) => event.snapshot.value);
  }
}

/// Coups et révélation stockés dans Realtime Database (issue #2123).
/// Même contrat que FirestoreMoveStore : [MoveStore] et [RevealStore].
class RtdbMoveStore implements MoveStore, RevealStore {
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
    final raw = db.watchChildren(
      rtdbMovesPath(roomCode),
      startAtKey: rtdbMoveKey(index),
    );
    return raw.map((data) => decodeRtdbMoves(data, index));
  }

  @override
  Future<void> publish(RevealRecord? reveal) {
    final path = rtdbRevealPath(roomCode);
    if (reveal == null) return db.remove(path);
    return db.set(path, reveal.toJson());
  }

  @override
  Stream<RevealRecord?> watchReveal() {
    return db.watchValue(rtdbRevealPath(roomCode)).map(decodeRtdbReveal);
  }

  /// Vrai quand cet appareil est connecté à Realtime Database (équivalent de watchOnline).
  Stream<bool> watchOnline() {
    return db.watchValue('.info/connected').map((value) => value == true);
  }
}

/// Coups de Domino stockés dans Realtime Database sous domino_moves/{code}/{index} (#2123).
/// Même contrat que FirestoreDominoMoveStore : un index ne peut être écrit qu'une fois.
class RtdbDominoMoveStore implements DominoMoveStore {
  RtdbDominoMoveStore({required this.db, required this.roomCode});

  final RtdbMoveDb db;
  final String roomCode;

  @override
  Future<void> append(DominoMoveRecord move) {
    final path = '${rtdbDominoMovesPath(roomCode)}/${rtdbMoveKey(move.index)}';
    return db.set(path, move.toJson());
  }

  @override
  Stream<List<DominoMoveRecord>> watchMovesFrom(int index) {
    final raw = db.watchChildren(
      rtdbDominoMovesPath(roomCode),
      startAtKey: rtdbMoveKey(index),
    );
    return raw.map((data) => decodeRtdbDominoMoves(data, index));
  }
}

/// Coups au format commun dans Realtime Database (#2361), pour les jeux branchés
/// sur la synchronisation générique. Les règles refusent d'écraser un index.
class RtdbEnvelopeStore implements MoveEnvelopeStore {
  RtdbEnvelopeStore({required this.db, required this.roomCode});

  final RtdbMoveDb db;
  final String roomCode;

  @override
  Future<void> append(MoveEnvelope move) {
    final path = '${rtdbGameMovesPath(roomCode)}/${rtdbMoveKey(move.index)}';
    return db.set(path, move.toJson());
  }

  @override
  Stream<List<MoveEnvelope>> watchMovesFrom(int index) {
    final raw = db.watchChildren(
      rtdbGameMovesPath(roomCode),
      startAtKey: rtdbMoveKey(index),
    );
    return raw.map(
      (data) => _decodeChildren<MoveEnvelope>(
        data,
        index,
        MoveEnvelope.fromJson,
        (move) => move.index,
      ),
    );
  }
}
