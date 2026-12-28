import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/friend_invites.dart';
import 'package:kahwetne/core/multiplayer/invite_service.dart';
import 'package:kahwetne/core/multiplayer/network_guard.dart';
import 'package:kahwetne/core/multiplayer/presence_reader.dart';
import 'package:kahwetne/core/multiplayer/room_service.dart';

/// Refus simulé : enregistre l'appel et marque la salle comme refusée (#1975).
class _FakeDecliner implements RoomDecliner {
  _FakeDecliner(this.rooms);
  final _FakeRooms rooms;
  final List<String> declined = [];

  @override
  Future<void> decline(String code) async {
    declined.add(code);
    rooms.declinedCodes.add(code);
  }
}

/// Présence simulée : [online] décide si l'ami est connecté.
class _FakePresence implements PresenceReader {
  bool online = true;
  bool busy = false;
  int calls = 0;

  @override
  Future<bool> isBusy(String uid) async => busy;

  @override
  Future<bool> isOnline(String uid) async {
    calls++;
    return online;
  }
}

/// Invitations en mémoire. [result] simule la réponse de la base à l'écriture.
class _FakeInvites implements InviteGateway {
  bool friends = true;
  InviteWrite result = InviteWrite.written;

  /// Écriture sans confirmation serveur (délai dépassé, #1983).
  bool unconfirmed = false;
  final Map<String, FriendInvite> stored = {};
  final List<String> deleted = [];

  @override
  Future<bool> isFriend(String uid, String otherUid) async => friends;

  @override
  Future<InviteWrite> write(String targetUid, FriendInvite invite) async {
    if (unconfirmed) throw const ConnectionLostException();
    if (result == InviteWrite.written) stored[invite.id] = invite;
    return result;
  }

  @override
  Future<void> delete(String uid, String inviteId) async {
    deleted.add(inviteId);
    stored.remove(inviteId);
  }

  @override
  Stream<List<FriendInvite>> watch(String uid) => const Stream.empty();
}

/// Salles en mémoire : suit les créations, les adhésions et les annulations.
class _FakeRooms implements RoomGateway {
  final Map<String, List<String>> players = {};
  final List<String> cancelled = [];
  final List<String> declinedCodes = [];
  // Nombre d'annulations qui échouent avant de réussir (panne réseau simulée).
  int failingCancels = 0;
  JoinOutcome joinResult = JoinOutcome.joined;
  int joinCalls = 0;

  String? lastGameId;

  @override
  Future<bool> createRoom(
    String code,
    String uid,
    String playerId,
    String name, {
    String gameId = 'chkobba',
    int? target,
    bool payAll = false,
  }) async {
    players[code] = [uid];
    lastGameId = gameId;
    return true;
  }

  @override
  Future<JoinOutcome> joinRoom(
    String code,
    String uid,
    String playerId,
    String name,
  ) async {
    joinCalls++;
    return joinResult;
  }

  @override
  Future<void> deleteRoom(String code) async {
    if (failingCancels > 0) {
      failingCancels--;
      throw StateError('réseau');
    }
    cancelled.add(code);
    players.remove(code);
  }
}

void main() {
  late _FakeInvites invites;
  late _FakeRooms rooms;
  late _FakePresence presence;
  late _FakeDecliner decliner;
  late InviteService service;
  final now = DateTime(2026, 12, 14, 10);
  DateTime clock() => now;

  setUp(() {
    invites = _FakeInvites();
    rooms = _FakeRooms();
    presence = _FakePresence();
    decliner = _FakeDecliner(rooms);
    service = InviteService(
      invites: invites,
      rooms: RoomService(gateway: rooms),
      presence: presence,
      decliner: decliner,
      clock: clock,
    );
  });

  Future<FriendInvite> sendOne() async {
    final refusal = await service.send(
      fromUid: 'alice',
      playerId: 'p1',
      name: 'Alice',
      targetUid: 'bob',
      game: 'rami',
    );
    expect(refusal, isNull);
    return invites.stored.values.single;
  }

  test('envoi à un ami crée la salle et l\'invitation', () async {
    final invite = await sendOne();
    expect(invite.fromUid, 'alice');
    expect(invite.game, 'rami');
    expect(rooms.players.containsKey(invite.roomId), isTrue);
  });

  test('l\'invitation expire après kInviteTtl (60 s)', () async {
    final invite = await sendOne();
    expect(invite.expiresAt, now.add(kInviteTtl));
  });

  test('pas d\'envoi à un non-ami : aucune salle créée', () async {
    invites.friends = false;
    final refusal = await service.send(
      fromUid: 'alice',
      playerId: 'p1',
      name: 'Alice',
      targetUid: 'bob',
      game: 'rami',
    );
    expect(refusal, InviteRefusal.notFriends);
    expect(rooms.players, isEmpty);
  });

  test('refus de la base libère la salle créée', () async {
    invites.result = InviteWrite.refused;
    final refusal = await service.send(
      fromUid: 'alice',
      playerId: 'p1',
      name: 'Alice',
      targetUid: 'bob',
      game: 'rami',
    );
    expect(refusal, InviteRefusal.blockedByTarget);
    expect(rooms.cancelled, hasLength(1));
    expect(rooms.players, isEmpty);
  });

  test('accepter rejoint la salle et supprime l\'invitation', () async {
    final invite = await sendOne();
    final outcome = await service.accept(
      uid: 'bob',
      playerId: 'p2',
      name: 'Bob',
      invite: invite,
    );
    expect(outcome, JoinOutcome.joined);
    expect(rooms.joinCalls, 1);
    expect(invites.deleted, [invite.id]);
  });

  test('invitation expirée : rien rejoint, invitation supprimée', () async {
    final invite = FriendInvite(
      id: 'alice_rami',
      fromUid: 'alice',
      game: 'rami',
      roomId: 'ROOM0',
      expiresAt: now.subtract(const Duration(seconds: 1)),
    );
    final outcome = await service.accept(
      uid: 'bob',
      playerId: 'p2',
      name: 'Bob',
      invite: invite,
    );
    expect(outcome, isNull);
    expect(rooms.joinCalls, 0);
    expect(invites.deleted, ['alice_rami']);
  });

  test('une salle pleine ne supprime pas l\'invitation', () async {
    final invite = await sendOne();
    rooms.joinResult = JoinOutcome.full;
    final outcome = await service.accept(
      uid: 'bob',
      playerId: 'p2',
      name: 'Bob',
      invite: invite,
    );
    expect(outcome, JoinOutcome.full);
    expect(invites.deleted, isEmpty);
  });

  test('refuser marque la salle refusée et supprime l\'invitation', () async {
    final invite = await sendOne();
    await service.decline(uid: 'bob', invite: invite);
    expect(invites.deleted, [invite.id]);
    expect(decliner.declined, [invite.roomId]);
    expect(rooms.cancelled, isEmpty, reason: 'salle conservée');
  });

  test('dismiss retire l\'invitation sans toucher à la salle', () async {
    final invite = await sendOne();
    await service.dismiss(uid: 'bob', invite: invite);
    expect(invites.deleted, [invite.id]);
    expect(rooms.cancelled, isEmpty);
  });

  test('l\'expéditeur annule son invitation et libère la salle', () async {
    final invite = await sendOne();
    await service.cancel(targetUid: 'bob', invite: invite);
    expect(invites.deleted, [invite.id]);
    expect(rooms.cancelled, [invite.roomId]);
  });

  test('la salle reçoit le jeu de l\'invitation (#2133)', () async {
    await service.send(
      fromUid: 'alice',
      playerId: 'p1',
      name: 'Alice',
      targetUid: 'bob',
      game: 'domino',
    );
    expect(rooms.lastGameId, 'domino');
  });

  test('onSent reçoit le code de la salle créée pour le défi', () async {
    String? sentRoom;
    final refusal = await service.send(
      fromUid: 'alice',
      playerId: 'p1',
      name: 'Alice',
      targetUid: 'bob',
      game: 'chkobba',
      onSent: (roomId) => sentRoom = roomId,
    );
    expect(refusal, isNull);
    final invite = invites.stored.values.single;
    expect(sentRoom, isNotNull);
    expect(sentRoom, invite.roomId);
  });

  test('ami hors ligne : refus, aucune salle ni invitation', () async {
    presence.online = false;
    final refusal = await service.send(
      fromUid: 'alice',
      playerId: 'p1',
      name: 'Alice',
      targetUid: 'bob',
      game: 'rami',
    );
    expect(refusal, InviteRefusal.targetOffline);
    expect(rooms.players, isEmpty);
    expect(invites.stored, isEmpty);
  });

  test('ami en partie : refus, aucune salle ni invitation (#2137)', () async {
    presence.busy = true;
    final refusal = await service.send(
      fromUid: 'alice',
      playerId: 'p1',
      name: 'Alice',
      targetUid: 'bob',
      game: 'rami',
    );
    expect(refusal, InviteRefusal.targetBusy);
    expect(rooms.players, isEmpty);
    expect(invites.stored, isEmpty);
  });

  test('ami en ligne : l\'envoi passe et la présence est lue', () async {
    presence.online = true;
    final invite = await sendOne();
    expect(invite.roomId, isNotEmpty);
    expect(presence.calls, 1);
  });

  test('non-ami : la présence n\'est pas interrogée', () async {
    invites.friends = false;
    await service.send(
      fromUid: 'alice',
      playerId: 'p1',
      name: 'Alice',
      targetUid: 'bob',
      game: 'rami',
    );
    expect(presence.calls, 0);
  });

  test('refus : le serveur est prévenu avant l\'invitation', () async {
    final invite = await sendOne();
    await service.decline(uid: 'bob', invite: invite);
    expect(decliner.declined, [invite.roomId]);
    expect(invites.deleted, [invite.id]);
    expect(rooms.cancelled, isEmpty, reason: 'salle conservée');
  });

  test('annulation d\'un défi envoyé supprime tout', () async {
    final invite = await sendOne();
    await service.cancelSent(
      fromUid: 'alice',
      targetUid: 'bob',
      game: 'rami',
      roomId: invite.roomId,
    );
    expect(invites.deleted, [invite.id]);
    expect(rooms.cancelled, [invite.roomId]);
    expect(
      decliner.declined,
      isEmpty,
      reason: 'une annulation n\'est pas un refus',
    );
  });

  test('annulation : la salle est supprimée avant l\'invitation', () async {
    final invite = await sendOne();
    await service.cancel(targetUid: 'bob', invite: invite);
    expect(rooms.cancelled, [invite.roomId]);
    expect(invites.deleted, [invite.id]);
  });

  test('annulation : un échec réseau est réessayé une fois', () async {
    final invite = await sendOne();
    rooms.failingCancels = 1;
    await service.cancel(targetUid: 'bob', invite: invite);
    expect(rooms.cancelled, [invite.roomId]);
    expect(invites.deleted, [invite.id]);
  });

  test('annulation : deux échecs remontent, l\'invitation reste', () async {
    final invite = await sendOne();
    rooms.failingCancels = 2;
    final failed = service.cancel(targetUid: 'bob', invite: invite);
    await expectLater(failed, throwsA(isA<StateError>()));
    expect(rooms.cancelled, isEmpty);
    expect(invites.deleted, isEmpty);
    expect(invites.stored, contains(invite.id));
  });

  test('double tap sur Défier : un seul envoi, le second est refusé', () async {
    final first = service.send(
      fromUid: 'alice',
      playerId: 'p1',
      name: 'Alice',
      targetUid: 'bob',
      game: 'rami',
    );
    final second = await service.send(
      fromUid: 'alice',
      playerId: 'p1',
      name: 'Alice',
      targetUid: 'bob',
      game: 'rami',
    );
    expect(second, InviteRefusal.alreadyPending);
    expect(await first, isNull);
    expect(rooms.players, hasLength(1));
    expect(invites.stored, hasLength(1));
  });

  test('double tap sur Accepter : une seule adhésion', () async {
    final invite = await sendOne();
    final first = service.accept(
      uid: 'bob',
      playerId: 'p2',
      name: 'Bob',
      invite: invite,
    );
    final second = await service.accept(
      uid: 'bob',
      playerId: 'p2',
      name: 'Bob',
      invite: invite,
    );
    expect(second, isNull);
    expect(await first, JoinOutcome.joined);
    expect(rooms.joinCalls, 1);
  });

  test('sans confirmation : rien d\'affiché, salle libérée', () async {
    invites.unconfirmed = true;
    final sending = service.send(
      fromUid: 'alice',
      playerId: 'p1',
      name: 'Alice',
      targetUid: 'bob',
      game: 'rami',
    );
    await expectLater(sending, throwsA(isA<ConnectionLostException>()));
    expect(rooms.players, isEmpty);
    expect(invites.stored, isEmpty);
  });
}
