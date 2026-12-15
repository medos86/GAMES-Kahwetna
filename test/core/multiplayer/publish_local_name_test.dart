import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/public_names.dart';
import 'package:kahwetne/core/multiplayer/publish_local_name.dart';

class _MemoryNames implements PublicNames {
  final Map<String, String> store = {};

  @override
  Future<void> publish(String uid, String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    store[uid] = trimmed;
  }

  @override
  Future<String?> nameOf(String uid) async => store[uid];
}

void main() {
  test('publie le pseudo sous l\'uid connecté', () async {
    final names = _MemoryNames();
    await publishNameFor(
      signIn: () async => 'alice',
      names: names,
      name: 'Sfaxi_Lion',
    );
    expect(await names.nameOf('alice'), 'Sfaxi_Lion');
  });

  test('sans uid connecté, rien n\'est publié', () async {
    final names = _MemoryNames();
    await publishNameFor(
      signIn: () async => null,
      names: names,
      name: 'Sfaxi_Lion',
    );
    expect(names.store, isEmpty);
  });

  test('un pseudo vide n\'est pas publié', () async {
    final names = _MemoryNames();
    await publishNameFor(
      signIn: () async => 'bob',
      names: names,
      name: '   ',
    );
    expect(await names.nameOf('bob'), isNull);
  });
}
