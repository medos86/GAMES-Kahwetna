part of '../rami_screen.dart';

/// Facteur d'agrandissement des cartes Rami (lisibilité sur téléphone), défini dans rami_hand_layout.dart (#314).
const double _ramiCardScale = ramiHandCardScale;

/// Clé partagée avec le mode sans pub (même nom que le web).
// Palette de table partagée (issues #633 et #634) : tapis vert BD, encre noire.
const _feltColor = ComicPalette.felt;
const _frameColor = ComicPalette.ink;
const _goldColor = ComicPalette.gold;
const _dragThreshold = 8.0;

/// Pseudos des sièges : « Toi » pour le joueur, puis le pseudo fixe de l'avatar de chaque adversaire.
/// Mis à jour quand les avatars de la partie sont connus (voir rami_screen.dart).
List<String> _seatNames =
    seatNamesFromAvatars([defaultAvatar.id, ...tableAiAvatarIds]);

/// Pseudos des sièges à partir des identifiants d'avatar : « Toi » puis le pseudo de chaque adversaire (#2106).
List<String> seatNamesFromAvatars(List<String> avatarIds) {
  return [
    'Toi',
    for (var seat = 1; seat < 4; seat++) pseudoForAvatar(avatarIds[seat]),
  ];
}

/// Remplace les pseudos des sièges à partir de leurs identifiants d'avatar.
void setRamiSeatNames(List<String> avatarIds) {
  _seatNames = seatNamesFromAvatars(avatarIds);
}

/// Couleur de chaque siège : bordure du paquet et étiquette du joueur qui l'a posé (#537).
const _seatColors = [
  Color(0xFF60A5FA), // Toi : bleu
  Color(0xFFF87171), // Ali : rouge
  Color(0xFFA3E635), // Karim : vert
  Color(0xFFC084FC), // Sami : violet
];

/// Nom du joueur qui a posé un paquet, ou null si le siège est inconnu (#537).
String? ramiOwnerName(int owner) =>
    owner >= 0 && owner < _seatNames.length ? _seatNames[owner] : null;
