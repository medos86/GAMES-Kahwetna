import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/services/persistent_game_controller.dart';
import 'package:kahwetne/core/services/saved_game_store.dart';
import 'package:kahwetne/core/stats/game_kpis.dart';
import 'package:kahwetne/core/stats/game_record.dart';
import 'package:kahwetne/core/stats/game_result_mapping.dart';
import 'package:kahwetne/core/stats/game_stats_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Controller extends PersistentGameController {
  _Controller()
      : super(store: const SharedPreferencesSavedGameStore(), gameKey: 'rami');

  @override
  Map<String, dynamic>? snapshot() => {'n': 1};

  @override
  void applySnapshot(Map<String, dynamic> json) {}

  @override
  void startFresh() {}

  @override
  void newGame() {}
}

void main() {
  final at = DateTime(2026, 12, 1);

  test('un abandon survit à la sérialisation', () {
    final r = abandonedRecord(game: 'rami', at: at, difficulty: 'moyen');
    final back = GameRecord.fromJson(r.toJson())!;
    expect(back.abandoned, isTrue);
    expect(back.won, isFalse);
    expect(back.difficulty, 'moyen');
  });

  test('les abandons sont comptés à part', () {
    final kpis = GameKpis.compute([
      GameRecord(game: 'rami', playedAt: at, won: true, score: 40),
      abandonedRecord(game: 'rami', at: at),
    ]);
    expect(kpis.played, 1);
    expect(kpis.abandoned, 1);
    expect(kpis.winRate, 1);
    expect(kpis.currentStreak, 1);
  });

  test('abandonner la partie sauvegardée enregistre un arrêt', () async {
    SharedPreferences.setMockInitialValues({
      SharedPreferencesSavedGameStore.keyFor('rami'): '{"n":1}',
    });
    final c = _Controller();
    await c.restore();
    await c.discardSaved();
    await Future<void>.delayed(Duration.zero);
    final records = await const SharedPreferencesGameStatsStore().load('rami');
    expect(records.single.abandoned, isTrue);
  });

  test('sans partie sauvegardée, aucun arrêt', () async {
    SharedPreferences.setMockInitialValues({});
    final c = _Controller();
    await c.restore();
    await c.discardSaved();
    await Future<void>.delayed(Duration.zero);
    final records = await const SharedPreferencesGameStatsStore().load('rami');
    expect(records, isEmpty);
  });
}
