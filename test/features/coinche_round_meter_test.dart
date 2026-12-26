import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/i18n/app_language.dart';
import 'package:kahwetne/features/coinche/coinche_round_meter.dart';
import 'package:kahwetne/game/coinche.dart';
import 'package:material_ui/material_ui.dart';

// Issue #2223 : points ramassés et objectif de chaque équipe pendant la manche.
RoundState _round({
  int value = 90,
  int ns = 0,
  int ew = 0,
  Team? belote,
  Map<Team, int> annonces = const {Team.ns: 0, Team.ew: 0},
  List<CoincheCard> played = const [],
  CoinchePhase phase = CoinchePhase.playing,
  Seat? lastWinner,
}) =>
    dealRound(Seat.east, () => 0.5).copyWith(
      phase: phase,
      contract: Contract(
        seat: Seat.south,
        value: value,
        mode: Suit.coupes,
        multiplier: 1,
      ),
      pointsWon: {Team.ns: ns, Team.ew: ew},
      belote: belote,
      annonces: annonces,
      played: played,
      lastWinner: lastWinner,
    );

const _trumpKing = CoincheCard(
  suit: Suit.coupes,
  rank: CoincheRank.roi,
  id: 'coupes-R',
);

void main() {
  tearDown(() => appLanguage.value = AppLanguage.fr);

  test('rien avant le jeu de la carte', () {
    expect(roundProgress(dealRound(Seat.east, () => 0.5)), isNull);
  });

  test('preneur : objectif = contrat, belote et annonces comptent', () {
    final p = roundProgress(
      _round(ns: 50, belote: Team.ns, annonces: {Team.ns: 20, Team.ew: 0}),
    )!;
    expect(p[Team.ns]!.points, 90);
    expect(p[Team.ns]!.goal, 90);
    expect(p[Team.ns]!.reached, isTrue);
    // La défense doit alors ramasser 163 + 40 - 90.
    expect(p[Team.ew]!.goal, 113);
  });

  test('défense : la chute attend que la belote ne soit plus possible', () {
    final hidden = roundProgress(_round(ew: 75))![Team.ew]!;
    expect(hidden.goal, 73);
    expect(hidden.remaining, 0);
    expect(hidden.reached, isFalse);
    expect(
      coincheMeterStatus(hidden, attackReached: false, contractSet: false),
      'Chute, sauf belote',
    );
    final sure = roundProgress(_round(ew: 75, played: [_trumpKing]))!;
    expect(sure[Team.ew]!.reached, isTrue);
  });

  test('le seuil de chute correspond au score final', () {
    for (final ew in [72, 73]) {
      final round = _round(
        ns: 152 - ew,
        ew: ew,
        phase: CoinchePhase.done,
        lastWinner: Seat.south,
        played: [_trumpKing],
      );
      expect(scoreRound(round)!.made, ew < 73);
      expect(roundProgress(round)![Team.ew]!.reached, ew >= 73);
      expect(roundProgress(round)![Team.ns]!.reached, ew < 73);
    }
  });

  test('textes d’état dans les trois langues', () {
    final p = roundProgress(_round(ns: 30))!;
    for (final lang in AppLanguage.values) {
      appLanguage.value = lang;
      for (final team in Team.values) {
        final text = coincheMeterStatus(
          p[team]!,
          attackReached: false,
          contractSet: false,
        );
        expect(text, isNot(contains('coinche')));
        expect(text, isNot(contains('{n}')));
      }
    }
  });

  testWidgets('la jauge affiche les deux équipes sur petit écran', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 308,
            child: CoincheRoundMeter(round: _round(ns: 54, ew: 32)),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('54 / 90'), findsOneWidget);
    expect(find.text('32 / 73'), findsOneWidget);
    expect(find.text('Encore 36'), findsOneWidget);
    expect(find.text('Chute : encore 41'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('la jauge est absente pendant les enchères', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: CoincheRoundMeter(round: dealRound(Seat.east, () => 0.5)),
      ),
    );
    expect(find.byKey(const ValueKey('meter:ns')), findsNothing);
  });
}
