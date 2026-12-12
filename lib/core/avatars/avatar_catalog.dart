/// États visuels d'un avatar (issue #541).
enum AvatarState { neutral, happy, angry }

/// Un personnage : un identifiant stable, un pseudo fixe et une image par état.
class Avatar {
  const Avatar(this.id, [this.pseudo = '']);

  final String id;

  /// Pseudo affiché pour ce personnage dans toutes les parties ('' si non renseigné).
  final String pseudo;

  /// Chemin de l'image de ce personnage pour un état donné.
  String assetFor(AvatarState state) =>
      'assets/images/avatars/${state.name}/$id.webp';
}

/// Les 16 personnages, dans l'ordre de la grille de choix (#1211).
/// Les identifiants sont des clés de sauvegarde stables : ils ne changent pas.
/// Image associée : tropical, hijab, professeur, punk, surfeur, gangster,
/// cowboy, astronaute, magicien, chef, rockeur, roi, basketball, hipster,
/// ninja, vacances.
const List<Avatar> avatarCatalog = [
  Avatar('boy_tn', 'Ahmed'),
  Avatar('girl_scarf', 'Salma'),
  Avatar('young_man', 'Youssef'),
  Avatar('girl_hat', 'Ines'),
  Avatar('boy_glasses', 'Mehdi'),
  Avatar('redhead', 'Amira'),
  Avatar('man_keffiyeh', 'Hedi'),
  Avatar('woman_hijab', 'Leila'),
  Avatar('lion', 'Karim'),
  Avatar('horse', 'Sami'),
  Avatar('camel', 'Rami'),
  Avatar('dolphin', 'Nour'),
  Avatar('panda', 'Ali'),
  Avatar('penguin', 'Hamza'),
  Avatar('tiger', 'Walid'),
  Avatar('cat', 'Toi'),
];

/// Repli quand l'identifiant demandé est absent ou inconnu (ex. ancienne sauvegarde).
const Avatar defaultAvatar = Avatar('cat', 'Toi');

/// Pseudo fixe de l'avatar d'identifiant [id] (repli : pseudo de [defaultAvatar]).
String pseudoForAvatar(String? id) {
  final pseudo = avatarById(id).pseudo;
  return pseudo.isEmpty ? defaultAvatar.pseudo : pseudo;
}

/// Retourne l'avatar d'identifiant [id], ou [defaultAvatar] si inconnu.
Avatar avatarById(String? id) {
  for (final avatar in avatarCatalog) {
    if (avatar.id == id) return avatar;
  }
  return defaultAvatar;
}
