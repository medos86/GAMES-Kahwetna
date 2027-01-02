import 'dart:math' as math;

/// Paquets liés de la main Rami (#2018) : des cartes attachées, affichées serrées.
/// Purement visuel : les règles de jeu ne lisent jamais ces liens.
class RamiHandLinks {
  final List<List<String>> _groups = [];

  /// Paquets liés, chacun en lecture seule.
  List<List<String>> get groups => [
        for (final group in _groups) List.unmodifiable(group),
      ];

  bool get isEmpty => _groups.isEmpty;

  /// Index du paquet lié de la carte [id], ou null si elle est libre.
  int? groupIndexOf(String id) {
    for (var g = 0; g < _groups.length; g++) {
      if (_groups[g].contains(id)) return g;
    }
    return null;
  }

  /// Cartes du paquet lié de [id] (dans l'ordre du lien), ou [id] seule si elle est libre.
  List<String> membersOf(String id) {
    final g = groupIndexOf(id);
    return g == null ? [id] : List.of(_groups[g]);
  }

  /// Vrai si [a] et [b] sont dans le même paquet lié.
  bool sameGroup(String a, String b) {
    final group = groupIndexOf(a);
    return group != null && group == groupIndexOf(b);
  }

  /// Lie [ids] en un seul paquet. Les paquets déjà touchés fusionnent avec lui, donc
  /// rattacher une carte à un paquet lié le rejoint. Sans effet sous deux cartes.
  void link(List<String> ids) {
    if (ids.length < 2) return;
    final merged = <String>[];
    for (final id in ids) {
      final g = groupIndexOf(id);
      if (g != null) {
        for (final member in _groups[g]) {
          if (!merged.contains(member)) merged.add(member);
        }
        _groups.removeAt(g);
      } else if (!merged.contains(id)) {
        merged.add(id);
      }
    }
    _groups.add(merged);
  }

  /// Défait le paquet lié de la carte [id] : ses cartes redeviennent libres.
  void unlink(String id) {
    final g = groupIndexOf(id);
    if (g != null) _groups.removeAt(g);
  }

  /// Ne garde que les cartes de [ids] (la main) : une carte sortie de la main perd son lien,
  /// un paquet de moins de deux cartes est défait (#2377).
  void retain(Set<String> ids) {
    for (final group in _groups) {
      group.removeWhere((id) => !ids.contains(id));
    }
    _groups.removeWhere((group) => group.length < 2);
  }

  /// Retire tout lien.
  void clear() => _groups.clear();
}

/// Couleurs des paquets liés, une par paquet (dans l'ordre de création).
const List<int> ramiLinkColorValues = [
  0xFFE53935,
  0xFF1E88E5,
  0xFF43A047,
  0xFF8E24AA,
  0xFFFB8C00,
];

/// Pas entre deux cartes voisines d'un même paquet lié, en fraction de la largeur d'une carte.
const double ramiLinkTightRatio = 0.35;

/// Pas entre deux paquets (ou deux cartes libres), en fraction de la largeur d'une carte.
const double ramiLinkLooseRatio = 0.8;

/// Coin gauche relatif (depuis 0) de chaque carte de la main liée (#2018).
/// [joinedToNext] : pour chaque carte sauf la dernière, vrai si elle partage son paquet avec
/// la suivante. Les pas sont ensuite ramenés dans [maxW] au besoin.
List<double> ramiHandLinkedLefts(
  List<bool> joinedToNext,
  double cardWidth,
  double maxW,
) {
  final count = joinedToNext.length + 1;
  final lefts = <double>[0];
  for (var i = 0; i < joinedToNext.length; i++) {
    final ratio = joinedToNext[i] ? ramiLinkTightRatio : ramiLinkLooseRatio;
    lefts.add(lefts.last + cardWidth * ratio);
  }
  if (count == 1) return lefts;
  final span = lefts.last;
  final room = math.max(0.0, maxW - cardWidth);
  if (span <= room || span == 0) return lefts;
  final scale = room / span;
  return [for (final left in lefts) left * scale];
}
