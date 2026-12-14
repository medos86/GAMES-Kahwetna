import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/friend_request_service.dart';
import 'package:kahwetne/core/multiplayer/friend_requests.dart';

/// Graphe en mémoire. [refuseWrites] simule une écriture refusée (blocage).
class _FakeGraph implements FriendGraph {
  final Map<String, String?> codes = {};
  final Map<String, Set<String>> friends = {};
  final Map<String, Set<String>> requests = {};
  final Set<String> refuseWrites = {};
  final Map<String, Set<String>> blocks = {};

  @override
  Future<String?> ownerOfCode(String code) async => codes[code];

  @override
  Future<bool> isFriend(String uid, String otherUid) async {
    return friends[uid]?.contains(otherUid) ?? false;
  }

  @override
  Future<int> friendCount(String uid) async => friends[uid]?.length ?? 0;

  @override
  Future<bool> writeRequest(String toUid, String fromUid) async {
    if (refuseWrites.contains(toUid)) return false;
    requests.putIfAbsent(toUid, () => {}).add(fromUid);
    return true;
  }

  @override
  Future<void> deleteRequest(String toUid, String fromUid) async {
    requests[toUid]?.remove(fromUid);
  }

  @override
  Future<void> writeFriendship(String ownerUid, String friendUid) async {
    friends.putIfAbsent(ownerUid, () => {}).add(friendUid);
  }

  @override
  Future<void> removeFriendship(String uid, String friendUid) async {
    friends[uid]?.remove(friendUid);
  }

  @override
  Future<void> setBlock(String uid, String blockedUid) async {
    blocks.putIfAbsent(uid, () => {}).add(blockedUid);
  }

  @override
  Stream<List<String>> incomingFrom(String uid) => const Stream.empty();

  @override
  Stream<List<String>> friendsOf(String uid) => const Stream.empty();
}

void main() {
  late _FakeGraph graph;
  late FriendRequestService service;

  setUp(() {
    graph = _FakeGraph()..codes['ABC234'] = 'bob';
    service = FriendRequestService(graph: graph);
  });

  test('un code valide envoie une demande au propriétaire', () async {
    final result = await service.sendByCode(fromUid: 'alice', code: 'abc234');
    expect(result, SendOutcome.sent);
    expect(graph.requests['bob'], {'alice'});
  });

  test('un code mal formé est refusé sans appel à la base', () async {
    final result = await service.sendByCode(fromUid: 'alice', code: 'AB0');
    expect(result, SendOutcome.invalidCode);
    expect(graph.requests, isEmpty);
  });

  test('un code inconnu ou désactivé ne trouve personne', () async {
    final result = await service.sendByCode(fromUid: 'alice', code: 'ZZZ999');
    expect(result, SendOutcome.unknownCode);
  });

  test('on ne s\'envoie pas une demande à soi-même', () async {
    graph.codes['MNPQ22'] = 'alice';
    final result = await service.sendByCode(fromUid: 'alice', code: 'MNPQ22');
    expect(result, SendOutcome.self);
  });

  test('deux amis ne se redemandent pas', () async {
    graph.friends['alice'] = {'bob'};
    final result = await service.sendByCode(fromUid: 'alice', code: 'ABC234');
    expect(result, SendOutcome.alreadyFriends);
  });

  test('au plafond de 20 amis, plus de demande', () async {
    final full = {for (var i = 0; i < kMaxFriends; i++) 'p$i'};
    graph.friends['alice'] = full;
    final result = await service.sendByCode(fromUid: 'alice', code: 'ABC234');
    expect(result, SendOutcome.full);
  });

  test('une écriture refusée par la base donne un refus générique', () async {
    graph.refuseWrites.add('bob');
    final result = await service.sendByCode(fromUid: 'alice', code: 'ABC234');
    expect(result, SendOutcome.refused);
  });

  test('accepter ajoute les deux listes et supprime la demande', () async {
    graph.requests['bob'] = {'alice'};
    await service.accept(uid: 'bob', fromUid: 'alice');
    expect(graph.friends['bob'], {'alice'});
    expect(graph.friends['alice'], {'bob'});
    expect(graph.requests['bob'], isEmpty);
  });

  test('refuser supprime la demande sans ajouter d\'ami', () async {
    graph.requests['bob'] = {'alice'};
    await service.decline(uid: 'bob', fromUid: 'alice');
    expect(graph.requests['bob'], isEmpty);
    expect(graph.friends['bob'], isNull);
  });

  test('annuler retire la demande envoyée', () async {
    graph.requests['bob'] = {'alice'};
    await service.cancel(fromUid: 'alice', toUid: 'bob');
    expect(graph.requests['bob'], isEmpty);
  });

  test('retirer un ami ne touche que sa propre liste', () async {
    graph.friends['alice'] = {'bob'};
    graph.friends['bob'] = {'alice'};
    await service.removeFriend(uid: 'alice', friendUid: 'bob');
    expect(graph.friends['alice'], isEmpty);
    expect(graph.friends['bob'], {'alice'});
  });

  test('bloquer enregistre le blocage', () async {
    await service.block(uid: 'bob', otherUid: 'eve');
    expect(graph.blocks['bob'], {'eve'});
  });
}
