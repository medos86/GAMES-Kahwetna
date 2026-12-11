import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/multiplayer/move_sync.dart';
import '../../../core/multiplayer/online_link.dart';
import '../../../core/multiplayer/reconnect_machine.dart';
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
      return 'Somme incorrecte : prise refusée';
  }
}

/// Partie de Chkobba en ligne vue depuis un appareil (#1570).
///
/// La logique du plateau est partagée avec le solo (ChkobbaBoardLogic). L'adversaire
/// joue par la salle : pas d'IA, pas de sauvegarde locale.
/// La salle garde l'état dans son repère (créateur = Player.player) ; un appareil
/// arrivé second voit la partie avec les deux joueurs échangés (flipState).
class OnlineChkobbaController extends ChangeNotifier with ChkobbaBoardLogic {
  OnlineChkobbaController({
    required this.match,
    required this.targetScore,
    Stream<bool>? onlineStatus,
    ReconnectPolicy policy = const ReconnectPolicy(),
    Duration Function()? clock,
  })  : _link = OnlineLink(policy: policy),
        _clock = clock {
    match.onMove = _onMatchMove;
    initBoard(_viewOf(match.state));
    _sub = match.listen();
    _linkSub = onlineStatus?.listen(_onOnlineStatus);
  }

  final OnlineMatch match;

  @override
  final int targetScore;

  StreamSubscription<List<MoveRecord>>? _sub;

  /// Suivi de la coupure (#1347, #1561) : la reprise dure au plus la fenêtre de [ReconnectPolicy].
  final OnlineLink _link;
  final Duration Function()? _clock;
  final Stopwatch _watch = Stopwatch()..start();
  StreamSubscription<bool>? _linkSub;
  Timer? _retry;

  Duration get _now => _clock?.call() ?? _watch.elapsed;

  /// Vrai pendant une coupure : la reprise est en cours.
  bool get reconnecting => _link.machine.state == LinkState.reconnecting;

  /// Message à afficher quand la reprise a échoué, sinon null.
  String? get linkMessage => _link.userMessage;

  /// `online` vient de Firestore : faux quand les données viennent du cache.
  void _onOnlineStatus(bool online) {
    _link.onSnapshot(fromCache: !online, now: _now);
    _retry?.cancel();
    if (!online) _scheduleRetry();
    notifyListeners();
  }

  /// Une tentative de reprise par délai, jusqu'à l'abandon de la partie.
  void _scheduleRetry() {
    final delay = _link.nextRetry(_now);
    if (delay == null) return;
    _retry = Timer(delay, () {
      _link.onRetryFailed();
      _scheduleRetry();
      notifyListeners();
    });
  }

  /// Vrai si cet appareil n'est pas la place de la salle [Player.player] (le second arrivé).
  bool get _flipped => match.seats[match.myUid] != Player.player;

  ChkobbaState _viewOf(ChkobbaState roomState) =>
      _flipped ? flipState(roomState) : roomState;

  Player _viewPlayer(Player roomPlayer) =>
      _flipped ? flipPlayer(roomPlayer) : roomPlayer;

  ChkobbaMoveResult _viewResult(ChkobbaMoveResult roomResult) =>
      _flipped ? flipResult(roomResult) : roomResult;

  /// En ligne : mode manuel comme le solo manuel (le joueur choisit sa carte et ses cartes du tapis).
  @override
  ChkobbaMode get mode => ChkobbaMode.manuel;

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
    _linkSub?.cancel();
    _retry?.cancel();
    match.onMove = null;
    super.dispose();
  }
}
