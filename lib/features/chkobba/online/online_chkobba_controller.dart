import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/multiplayer/move_sync.dart';
import '../../../game/chkobba.dart';
import '../../../game/chkobba_perspective.dart';
import '../../../game/common.dart';
import '../chkobba_board_logic.dart';

/// Message affiché quand un coup est refusé par les règles ou par la salle (#1570).
String rejectionText(MoveRejection rejection) {
  switch (rejection) {
    case MoveRejection.notYourTurn:
      return 'Ce n\'est pas ton tour';
    case MoveRejection.cardNotInHand:
      return 'Cette carte n\'est plus dans ta main';
    case MoveRejection.illegalCapture:
      return 'Prise illégale : vérifie la capture obligatoire';
  }
}

/// Partie de Chkobba en ligne vue depuis un appareil (#1570).
///
/// La logique du plateau est partagée avec le solo (ChkobbaBoardLogic). L'adversaire
/// joue par la salle : pas d'IA, pas de sauvegarde locale.
/// La salle garde l'état dans son repère (créateur = Player.player) ; un appareil
/// arrivé second voit la partie avec les deux joueurs échangés (flipState).
class OnlineChkobbaController extends ChangeNotifier with ChkobbaBoardLogic {
  OnlineChkobbaController({required this.match, required this.targetScore}) {
    match.onMove = _onMatchMove;
    initBoard(_viewOf(match.state));
    _sub = match.listen();
  }

  final OnlineMatch match;

  @override
  final int targetScore;

  StreamSubscription<List<MoveRecord>>? _sub;

  /// Vrai si cet appareil n'est pas la place de la salle [Player.player] (le second arrivé).
  bool get _flipped => match.seats[match.myUid] != Player.player;

  ChkobbaState _viewOf(ChkobbaState roomState) =>
      _flipped ? flipState(roomState) : roomState;

  Player _viewPlayer(Player roomPlayer) =>
      _flipped ? flipPlayer(roomPlayer) : roomPlayer;

  ChkobbaMoveResult _viewResult(ChkobbaMoveResult roomResult) =>
      _flipped ? flipResult(roomResult) : roomResult;

  @override
  ChkobbaMode get mode => ChkobbaMode.automatique;

  @override
  RandomDouble? get dealRandom => null;

  @override
  ChkobbaState newGameState() =>
      throw StateError('partie en ligne : pas de nouvelle partie locale');

  /// v1 : pas de manche suivante en ligne (il faut une donne par manche, à traiter à part).
  @override
  ChkobbaState? nextRoundState(ChkobbaState finished) => null;

  /// L'adversaire joue par la salle : rien à programmer localement.
  @override
  void scheduleOpponentTurn() {}

  @override
  void commitPlayerMove(String cardId, List<String>? chosenIds) {
    final sent = match.play(cardId, chosenIds ?? const <String>[]);
    unawaited(sent.then<void>(_onSent, onError: _onSendError));
  }

  void _onSent(MoveRejection? rejection) {
    if (rejection != null) showFeedback(rejectionText(rejection));
  }

  void _onSendError(Object error, StackTrace stack) {
    showFeedback('Coup non envoyé, réessaie');
  }

  /// Un coup vient d'être appliqué à la salle : le nôtre (après envoi) ou celui de l'autre.
  void _onMatchMove(
    Player roomWho,
    String cardId,
    ChkobbaMoveResult roomResult,
  ) {
    commitMove(_viewPlayer(roomWho), cardId, _viewResult(roomResult));
  }

  @override
  void dispose() {
    _sub?.cancel();
    match.onMove = null;
    super.dispose();
  }
}
