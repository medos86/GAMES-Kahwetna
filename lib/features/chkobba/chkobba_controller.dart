import '../../core/services/persistent_game_controller.dart';
import '../../game/chkobba.dart';
import '../../game/chkobba_showcase.dart';
import '../../game/common.dart';
import 'chkobba_board_logic.dart';

export 'chkobba_board_logic.dart'
    show
        ChkobbaMode,
        PendingCapture,
        assignTableSlots,
        chkobbaCardLabel,
        describeMove;

/// Partie de Chkobba contre l'IA (solo). La logique du plateau est dans ChkobbaBoardLogic (#1570).
class ChkobbaController extends PersistentGameController
    with ChkobbaBoardLogic {
  ChkobbaController({
    required this.targetScore,
    required this.level,
    this.mode = ChkobbaMode.automatique,
    RandomDouble? random,
    ChkobbaState? initialState,
    super.store,
  })  : _random = random,
        super(gameKey: 'chkobba') {
    initBoard(
      initialState ?? newMatch(targetScore: targetScore, random: random),
    );
  }

  @override
  final int targetScore;
  final AiLevel level;
  @override
  final ChkobbaMode mode;
  final RandomDouble? _random;

  /// Décision de l'adversaire : prend-il une prise s'il en a une (facile seulement).
  bool _opponentCaptures = true;

  static const hayaDuration = chkobbaHayaDuration;

  /// Célébration plein tapis (#1189) : durée d'affichage.
  static const showcaseDuration =
      showcaseAnimationDuration + showcaseExitDuration;

  @override
  RandomDouble? get dealRandom => _random;

  @override
  ChkobbaState newGameState() =>
      newMatch(targetScore: targetScore, random: _random);

  @override
  ChkobbaState? nextRoundState(ChkobbaState finished) => dealRound(
        scores: finished.scores,
        starter: other(finished.starter),
        round: finished.round + 1,
        targetScore: finished.targetScore,
        random: _random,
      );

  @override
  void commitPlayerMove(String cardId, List<String>? chosenIds) {
    if (mode == ChkobbaMode.manuel) {
      final manual = playManual(
        game,
        Player.player,
        cardId,
        chosenIds ?? const [],
      );
      if (manual.refused) {
        showFeedback(chkobbaRefusedText);
        return;
      }
      commitMove(Player.player, cardId, manual);
      return;
    }
    final result = playCard(game, Player.player, cardId, chosenIds: chosenIds);
    commitMove(Player.player, cardId, result);
  }

  @override
  void scheduleOpponentTurn() {
    final revealed = revealedCardId;
    if (revealed == null) {
      // Phase 1 : l'adversaire choisit et montre sa carte.
      replaceTimer(const Duration(milliseconds: 1000), () {
        if (motionBusy) return;
        final move = chooseOpponentMove(game, level, random: _random);
        opponentChoiceId = move.cardId;
        _opponentCaptures = move.capture;
        notifyListeners();
        scheduleNext();
      });
    } else {
      // Phase 2 : il joue la carte montrée.
      replaceTimer(const Duration(milliseconds: 1200), () {
        if (motionBusy) return;
        final result = playCard(
          game,
          Player.opponent,
          revealed,
          discardOnly: !_opponentCaptures,
        );
        commitMove(Player.opponent, revealed, result);
      });
    }
  }

  @override
  Map<String, dynamic>? snapshot() =>
      game.winner != null ? null : game.toJson();

  @override
  void applySnapshot(Map<String, dynamic> json) =>
      initBoard(ChkobbaState.fromJson(json));

  @override
  void startFresh() => scheduleNext();

  @override
  void newGame() => startNewGame();
}
