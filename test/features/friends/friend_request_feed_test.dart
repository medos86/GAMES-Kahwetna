import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/friend_request_service.dart';
import 'package:kahwetne/features/friends/friend_request_feed.dart';

/// Faux dépôt : seule la lecture des demandes reçues est utilisée ici.
class _FakeGraph implements FriendGraph {
  _FakeGraph(this._incoming);

  final Stream<List<String>> _incoming;

  @override
  Stream<List<String>> incomingFrom(String uid) => _incoming;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('sans identifiant, le flux émet une liste vide (#1847)', () async {
    final stream = incomingRequestsFor(
      Future.value(null),
      _FakeGraph(Stream.value(const ['alice'])),
    );
    await expectLater(stream, emits(isEmpty));
  });

  test('avec identifiant, le flux suit les demandes reçues (#1847)', () async {
    final stream = incomingRequestsFor(
      Future.value('me'),
      _FakeGraph(Stream.value(const ['alice', 'bob'])),
    );
    await expectLater(stream, emits(['alice', 'bob']));
  });

  test('un nouvel abonné reçoit la dernière valeur (#1847)', () async {
    final stream = incomingRequestsFor(
      Future.value('me'),
      _FakeGraph(Stream.value(const ['alice'])),
    );
    await expectLater(stream, emits(['alice']));
    await expectLater(stream, emits(['alice']));
  });
}
