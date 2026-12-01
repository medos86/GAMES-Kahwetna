import 'package:flutter/material.dart';

import 'game_stats_screen.dart';

/// Identifiant du stockage des stats par route de jeu (#1245).
const statsGameIds = <String, String>{
  '/game': 'chkobba',
  '/domino': 'domino',
  '/coinche': 'coinche',
  '/ludo': 'ludo',
  '/rami': 'rami',
};

/// Identifiant du jeu pour sa route (« /rami » → « rami »). Null si inconnue.
String? statsGameIdFor(String route) => statsGameIds[route];

/// Ouvre le dashboard d'un jeu (#1245).
void openGameStats(
  BuildContext context, {
  required String game,
  required String title,
}) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => GameStatsScreen(game: game, title: title),
    ),
  );
}
