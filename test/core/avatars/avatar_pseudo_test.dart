import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/avatars/avatar_catalog.dart';

/// Chaque avatar porte un pseudo fixe, unique et stable (issue pseudos d'avatars).
void main() {
  test('chaque avatar a un pseudo non vide', () {
    for (final avatar in avatarCatalog) {
      expect(avatar.pseudo.trim(), isNotEmpty, reason: avatar.id);
    }
  });

  test('les pseudos sont uniques sur les 16 avatars', () {
    final pseudos = avatarCatalog.map((a) => a.pseudo).toList();
    expect(pseudos.toSet(), hasLength(pseudos.length));
  });

  test('pseudoForAvatar renvoie le pseudo de l\'avatar', () {
    expect(pseudoForAvatar('lion'), 'Mystico');
    expect(pseudoForAvatar('cat'), 'Toi');
  });

  test('pseudos inspirés du look et du métier (#2101)', () {
    const expected = {
      'boy_tn': 'Tropi',
      'girl_scarf': 'Yasmine',
      'young_man': 'Prof Atome',
      'girl_hat': 'Punky',
      'boy_glasses': 'Surfy',
      'redhead': 'Don Cigare',
      'man_keffiyeh': 'Shérif',
      'woman_hijab': 'Astro Lina',
      'lion': 'Mystico',
      'horse': 'Chef Tajine',
      'camel': 'Rocco',
      'dolphin': 'Hannibal',
      'panda': 'Dunkeur',
      'penguin': 'Latte',
      'tiger': 'Shinobi',
      'cat': 'Toi',
    };
    for (final entry in expected.entries) {
      expect(pseudoForAvatar(entry.key), entry.value, reason: entry.key);
    }
  });

  test('pseudos courts : 11 caractères maximum', () {
    for (final avatar in avatarCatalog) {
      final longueur = avatar.pseudo.length;
      expect(longueur, lessThanOrEqualTo(11), reason: avatar.pseudo);
    }
  });

  test('les 3 adversaires IA des tables sont dans le catalogue (#2106)', () {
    expect(tableAiAvatarIds, hasLength(3));
    for (final id in tableAiAvatarIds) {
      expect(avatarCatalog.map((a) => a.id), contains(id));
    }
    expect(tableAiAvatarIds.map(pseudoForAvatar).toList(),
        ['Mystico', 'Shinobi', 'Dunkeur']);
  });

  test('un identifiant inconnu prend le pseudo par défaut', () {
    expect(pseudoForAvatar('inconnu'), defaultAvatar.pseudo);
    expect(pseudoForAvatar(null), defaultAvatar.pseudo);
  });
}
