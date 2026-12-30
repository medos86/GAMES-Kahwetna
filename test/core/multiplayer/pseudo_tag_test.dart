import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/pseudo_tag.dart';
import 'package:kahwetne/core/multiplayer/public_names.dart';

class _Repo implements PublicProfileRepository {
  final Map<String, PublicProfile> profiles = {};
  final Map<String, String> keys = {};
  bool failClaim = false;
  int writes = 0;

  @override
  Future<PublicProfile> read(String uid) async =>
      profiles[uid] ?? (name: null, tag: null);

  @override
  Future<bool> claim(String key, String uid) async {
    if (failClaim) throw StateError('refusé');
    return keys.putIfAbsent(key, () => uid) == uid;
  }

  @override
  Future<void> write(String uid, String name, String? tag) async {
    writes++;
    profiles[uid] = (name: name, tag: tag);
  }
}

TaggedPublicNames _names(_Repo repo, List<String> tags) {
  var i = 0;
  return TaggedPublicNames(repo: repo, generate: () => tags[i++ % tags.length]);
}

void main() {
  test('le tag a 4 chiffres et la clé ignore la casse', () {
    final random = Random(1);
    for (var i = 0; i < 50; i++) {
      expect(generatePseudoTag(random: random), matches(r'^\d{4}$'));
    }
    expect(pseudoTagKey(' Sami ', '0042'), 'sami#0042');
    expect(pseudoTagKey('Émile', '0042'), 'Émile#0042');
  });

  test('deux homonymes reçoivent des tags différents', () async {
    final repo = _Repo();
    final names = _names(repo, ['1111', '1111', '2222']);
    await names.publish('alice', 'Sami');
    await names.publish('bob', 'sami');
    expect(await names.tagOf('alice'), '1111');
    expect(await names.tagOf('bob'), '2222');
    expect(await names.nameOf('bob'), 'sami');
  });

  test('republier ne change pas le tag et n’écrit rien', () async {
    final repo = _Repo();
    final names = _names(repo, ['1111', '2222']);
    await names.publish('alice', 'Sami');
    await names.publish('alice', 'Sami');
    expect(await names.tagOf('alice'), '1111');
    expect(repo.writes, 1);
  });

  test('réservation impossible : le pseudo reste publié', () async {
    final repo = _Repo()..failClaim = true;
    final names = _names(repo, ['1111']);
    await names.publish('alice', 'Sami');
    expect(await names.nameOf('alice'), 'Sami');
    expect(await names.tagOf('alice'), isNull);
  });

  test('un pseudo vide n’est pas publié', () async {
    final repo = _Repo();
    await _names(repo, ['1111']).publish('alice', '  ');
    expect(repo.writes, 0);
  });
}
