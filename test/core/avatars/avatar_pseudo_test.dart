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
    expect(pseudoForAvatar('lion'), 'Karim');
    expect(pseudoForAvatar('cat'), 'Toi');
  });

  test('un identifiant inconnu prend le pseudo par défaut', () {
    expect(pseudoForAvatar('inconnu'), defaultAvatar.pseudo);
    expect(pseudoForAvatar(null), defaultAvatar.pseudo);
  });
}
