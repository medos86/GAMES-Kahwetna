import 'package:flutter/material.dart';

import '../../../core/stats/game_record.dart';
import '../../../core/theme/comic_palette.dart';

/// Issue d'une partie (#2350) : couleur et icône, jamais la couleur seule.
enum GameOutcomeKind {
  win(ComicPalette.seatGreen, Icons.emoji_events_outlined, 'statsWin'),
  loss(ComicPalette.red, Icons.close, 'statsLoss'),
  stopped(ComicPalette.gold, Icons.pause, 'statsStopped');

  const GameOutcomeKind(this.color, this.icon, this.labelKey);

  final Color color;
  final IconData icon;
  final String labelKey;

  static GameOutcomeKind of(GameRecord r) => r.abandoned
      ? stopped
      : r.won
          ? win
          : loss;
}
