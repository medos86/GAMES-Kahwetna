import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_database/firebase_database.dart';

import '../../../core/multiplayer/firebase_anonymous.dart';
import '../../../core/multiplayer/firestore_deal_store.dart';
import '../../../core/multiplayer/firestore_room_gateway.dart';
import '../../../core/multiplayer/presence_rtdb.dart';
import '../../../core/multiplayer/room_service.dart';
import '../../../core/multiplayer/room_snapshot.dart';
import '../../../core/services/profile_store.dart';
import 'domino_online_session.dart';
import 'online_domino_room.dart';
import '../../../core/multiplayer/firestore_domino_move_store.dart';
import '../../../core/multiplayer/rtdb_deal_store.dart';
import '../../../core/multiplayer/rtdb_move_store.dart';

/// Dépendances réelles de la salle Domino en ligne (#2079).
OnlineDominoDeps liveOnlineDominoDeps() {
  final db = FirebaseFirestore.instance;
  return OnlineDominoDeps(
    roomService: RoomService(gateway: FirestoreRoomGateway(db: db)),
    signIn: firebaseAnonymousSignIn,
    onlineId: () => ensureOnlineId(),
    playerName: () async => (await loadProfile()).name.trim(),
    watchRoom: (code) => watchRoomInFirestore(db, code),
    start: (code, uid, players, targetScore) async {
      final match = await startOnlineDomino(
        dealStore: kRtdbDominoMoves
            ? RtdbDealStore(
                db: FirebaseRtdbMoveDb(FirebaseDatabase.instance),
                roomCode: code,
              )
            : FirestoreDealStore(db: db, roomCode: code),
        moveStore: kRtdbDominoMoves
            ? RtdbDominoMoveStore(
                db: FirebaseRtdbMoveDb(FirebaseDatabase.instance),
                roomCode: code,
              )
            : FirestoreDominoMoveStore(db: db, roomCode: code),
        myUid: uid,
        players: players,
        targetScore: targetScore,
      );
      // Présence RTDB : quitter ou perdre la connexion déclenche le forfait.
      final presence = RtdbPresence(
        db: FirebaseDatabase.instance,
        roomCode: code,
        uid: uid,
      );
      unawaited(presence.start().catchError((_) {}));
      match.leave = presence.stop;
      match.forfeitWinner =
          watchRoomInFirestore(db, code).map((r) => r?.forfeitWinnerUid);
      return match;
    },
  );
}
