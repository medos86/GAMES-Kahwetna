import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'game_record.dart';

/// Historique des parties, une liste par jeu (#1240).
abstract interface class GameStatsStore {
  Future<List<GameRecord>> load(String game);
  Future<void> append(GameRecord record);
  Future<void> clear(String game);
}

/// Stockage réel : `shared_preferences`, une clé JSON par jeu.
class SharedPreferencesGameStatsStore implements GameStatsStore {
  const SharedPreferencesGameStatsStore();

  static String keyFor(String game) => 'kahwetne-stats-$game';

  @override
  Future<List<GameRecord>> load(String game) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(keyFor(game));
    if (raw == null) return const [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return [
        for (final item in list)
          if (item is Map<String, dynamic> && GameRecord.fromJson(item) != null)
            GameRecord.fromJson(item)!,
      ];
    } on FormatException {
      await prefs.remove(keyFor(game));
      return const [];
    }
  }

  @override
  Future<void> append(GameRecord record) async {
    final prefs = await SharedPreferences.getInstance();
    final current = await load(record.game);
    final next = [...current, record];
    await prefs.setString(
      keyFor(record.game),
      jsonEncode([for (final r in next) r.toJson()]),
    );
  }

  @override
  Future<void> clear(String game) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(keyFor(game));
  }
}
