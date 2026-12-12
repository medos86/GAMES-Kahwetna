import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Adversaire récent : identifiant Firebase et dernier pseudo connu (issue #1638).
class RecentOpponent {
  const RecentOpponent({required this.id, required this.name});

  final String id;
  final String name;

  Map<String, String> toJson() => {'id': id, 'name': name};

  static RecentOpponent? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final id = raw['id'];
    final name = raw['name'];
    if (id is! String || name is! String || id.isEmpty) return null;
    return RecentOpponent(id: id, name: name);
  }
}

/// Nombre maximal d'adversaires gardés, le plus récent en premier.
const int kRecentOpponentsMax = 10;

const String _kRecentKey = 'recent_opponents_v1';

/// Ajoute [opponent] en tête, sans doublon, en gardant [kRecentOpponentsMax] entrées.
List<RecentOpponent> pushRecent(
  List<RecentOpponent> recents,
  RecentOpponent opponent,
) {
  final rest = recents.where((r) => r.id != opponent.id).toList();
  return [opponent, ...rest].take(kRecentOpponentsMax).toList();
}

/// Lit la liste stockée. Une donnée illisible donne une liste vide, sans erreur.
List<RecentOpponent> decodeRecents(String? raw) {
  if (raw == null || raw.isEmpty) return const [];
  try {
    final list = jsonDecode(raw) as List<dynamic>;
    return [
      for (final item in list)
        if (RecentOpponent.fromJson(item) case final r?) r,
    ].take(kRecentOpponentsMax).toList();
  } on FormatException {
    return const [];
  }
}

String encodeRecents(List<RecentOpponent> recents) =>
    jsonEncode([for (final r in recents) r.toJson()]);

/// Liste des adversaires récents, survit au redémarrage de l'appli.
Future<List<RecentOpponent>> loadRecentOpponents() async {
  final prefs = await SharedPreferences.getInstance();
  return decodeRecents(prefs.getString(_kRecentKey));
}

/// Mémorise un adversaire rencontré en ligne.
Future<void> rememberOpponent(RecentOpponent opponent) async {
  final prefs = await SharedPreferences.getInstance();
  final current = decodeRecents(prefs.getString(_kRecentKey));
  await prefs.setString(
    _kRecentKey,
    encodeRecents(pushRecent(current, opponent)),
  );
}
