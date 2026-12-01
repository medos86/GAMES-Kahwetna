import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/stats/game_record.dart';
import 'package:kahwetne/core/stats/game_stats_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final date = DateTime.utc(2026, 12, 1, 20);

  GameRecord record({bool won = true, int score = 10}) => GameRecord(
        game: 'rami',
        playedAt: date,
        won: won,
        score: score,
        difficulty: 'moyen',
        durationSeconds: 300,
      );

  test('GameRecord fait l aller-retour JSON sans perte', () {
    final json = record().toJson();
    expect(GameRecord.fromJson(json), record());
  });

  test('fromJson renvoie null si un champ obligatoire est invalide', () {
    expect(GameRecord.fromJson({'game': 'rami'}), isNull);
    expect(
      GameRecord.fromJson({
        'game': 'rami',
        'playedAt': 'pas une date',
        'won': true,
        'score': 1,
      }),
      isNull,
    );
  });

  test('append ajoute les parties et load les relit dans l ordre', () async {
    SharedPreferences.setMockInitialValues({});
    const store = SharedPreferencesGameStatsStore();
    await store.append(record(score: 1));
    await store.append(record(won: false, score: 2));
    final loaded = await store.load('rami');
    expect(loaded.map((r) => r.score), [1, 2]);
    expect(loaded.last.won, isFalse);
  });

  test('les parties sont isolées par jeu', () async {
    SharedPreferences.setMockInitialValues({});
    const store = SharedPreferencesGameStatsStore();
    await store.append(record());
    expect(await store.load('coinche'), isEmpty);
  });

  test('clear vide l historique du jeu', () async {
    SharedPreferences.setMockInitialValues({});
    const store = SharedPreferencesGameStatsStore();
    await store.append(record());
    await store.clear('rami');
    expect(await store.load('rami'), isEmpty);
  });

  test('un JSON corrompu est effacé et renvoie une liste vide', () async {
    SharedPreferences.setMockInitialValues({
      SharedPreferencesGameStatsStore.keyFor('rami'): '{pas du json',
    });
    const store = SharedPreferencesGameStatsStore();
    expect(await store.load('rami'), isEmpty);
  });
}
