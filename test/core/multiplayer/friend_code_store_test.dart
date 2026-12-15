import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/friend_code.dart';
import 'package:kahwetne/core/multiplayer/friend_code_store.dart';

/// Dépôt en mémoire. [taken] simule des codes déjà réservés par d'autres.
class _FakeRepo implements FriendCodeRepository {
  final Map<String, String> ownCode = {};
  final Map<String, String> owner = {};
  final Set<String> taken = {};
  final List<String> deactivated = [];

  @override
  Future<String?> readOwn(String uid) async => ownCode[uid];

  @override
  Future<bool> claim(String code, String uid) async {
    if (taken.contains(code) || owner.containsKey(code)) return false;
    owner[code] = uid;
    return true;
  }

  @override
  Future<void> writeOwn(String uid, String code) async {
    ownCode[uid] = code;
  }

  @override
  Future<void> deactivate(String code) async {
    deactivated.add(code);
  }
}

/// Codes prédéfinis, dans l'ordre : permet de contrôler les collisions.
FriendCodeStore storeWith(_FakeRepo repo, List<String> codes) {
  var next = 0;
  return FriendCodeStore(
    repo: repo,
    generate: () => codes[next++ % codes.length],
  );
}

void main() {
  test('ensure crée un code valide quand le joueur n\'en a pas', () async {
    final repo = _FakeRepo();
    final store = storeWith(repo, ['ABC234']);
    final code = await store.ensure('alice');
    expect(code, 'ABC234');
    expect(isValidFriendCode(code), isTrue);
    expect(repo.owner['ABC234'], 'alice');
    expect(repo.ownCode['alice'], 'ABC234');
  });

  test('ensure renvoie le code existant sans en créer un autre', () async {
    final repo = _FakeRepo()..ownCode['alice'] = 'KEEP22';
    final store = storeWith(repo, ['NEW333']);
    expect(await store.ensure('alice'), 'KEEP22');
    expect(repo.owner, isEmpty);
  });

  test('une collision de code est retentée avec un autre code', () async {
    final repo = _FakeRepo()..taken.add('ABC234');
    final store = storeWith(repo, ['ABC234', 'XYZ567']);
    expect(await store.ensure('alice'), 'XYZ567');
  });

  test('échec après le nombre maximal d\'essais', () async {
    final repo = _FakeRepo()..taken.addAll(['ABC234', 'XYZ567']);
    final store = storeWith(repo, ['ABC234', 'XYZ567']);
    expect(store.ensure('alice'), throwsStateError);
  });

  test('regenerate crée un nouveau code et désactive l\'ancien', () async {
    final repo = _FakeRepo();
    final store = storeWith(repo, ['ABC234', 'XYZ567']);
    await store.ensure('alice');
    final fresh = await store.regenerate('alice');
    expect(fresh, 'XYZ567');
    expect(repo.ownCode['alice'], 'XYZ567');
    expect(repo.deactivated, ['ABC234']);
  });

  test('regenerate sans ancien code ne désactive rien', () async {
    final repo = _FakeRepo();
    final store = storeWith(repo, ['ABC234']);
    await store.regenerate('alice');
    expect(repo.deactivated, isEmpty);
  });
}
