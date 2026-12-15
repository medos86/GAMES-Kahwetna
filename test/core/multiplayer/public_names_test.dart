import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/public_names.dart';

/// Faux dépôt en mémoire : même contrat que [FirestorePublicNames].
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
  test('publie puis relit le pseudo d\'un joueur', () async {
    final names = _MemoryNames();
    await names.publish('alice', 'Sfaxi_Lion');
    expect(await names.nameOf('alice'), 'Sfaxi_Lion');
  });

  test('un pseudo vide n\'est pas publié', () async {
    final names = _MemoryNames();
    await names.publish('bob', '   ');
    expect(await names.nameOf('bob'), isNull);
  });

  test('un joueur sans pseudo publié renvoie null', () async {
    expect(await _MemoryNames().nameOf('carol'), isNull);
  });
}
