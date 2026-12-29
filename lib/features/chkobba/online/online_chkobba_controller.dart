import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../../../core/audio/sounds.dart';
import '../../../core/feedback/haptics.dart';
import '../../../core/multiplayer/move_sync.dart';
import '../../../core/multiplayer/online_link.dart';
import '../../../core/multiplayer/reveal_sync.dart';
import '../../../core/multiplayer/reconnect_machine.dart';
import '../../../game/chkobba.dart';
import '../../../game/chkobba_perspective.dart';
import '../../../game/chkobba_turn_clock.dart';
import '../../../game/common.dart';
import '../../../core/stats/game_result_mapping.dart';
import '../chkobba_board_logic.dart';
import '../../../core/i18n/app_language.dart';

/// Délai avant d'afficher un coup adverse. Nul depuis #1685 : affichage dès réception.
const Duration kOpponentMoveDelay = Duration.zero;

/// Fréquence de vérification de la fin des animations avant un coup (#1678).
const Duration _motionPollInterval = Duration(milliseconds: 50);

/// Durée du récapitulatif de manche en ligne, puis accord automatique (#1845).
const int kRoundSummarySeconds = 10;

/// Message affiché quand un coup est refusé par les règles ou par la salle (#1570).
String rejectionText(MoveRejection rejection) {
  switch (rejection) {
    case MoveRejection.notYourTurn:
      return t('chkRejectNotTurn');
    case MoveRejection.cardNotInHand:
      return t('chkRejectNotInHand');
    case MoveRejection.illegalCapture:
      return t('chkRejectSum');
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
    Random? random,
    this.opponentMoveDelay = Duration.zero,
  })  : _link = OnlineLink(policy: policy),
        _clock = clock,
        _random = random ?? Random() {
    match.onMove = _onMatchMove;
    match.onRoundAdvanced = _closeSummaryForNextRound;
    initBoard(_viewOf(match.state));
    _sub = match.listen();
    _revealSub = match.listenReveal(_onReveal);
    _linkSub = onlineStatus?.listen(_onOnlineStatus);
    _startTurnClock();
  }

  final OnlineMatch match;

  @override
  final int targetScore;

  /// Pause avant d'afficher un coup adverse. Zéro : affichage immédiat.
  final Duration opponentMoveDelay;

  /// Coups à afficher, dans l'ordre (#1677) : le suivant attend la fin du précédent.
  Future<void> _queue = Future<void>.value();
  int _queued = 0;
  bool _disposed = false;

  StreamSubscription<List<MoveRecord>>? _sub;

  /// Carte que l'adversaire montre avant de jouer (#1616), comme la phase 1 du solo.
  StreamSubscription<RevealRecord?>? _revealSub;

  /// Suivi de la coupure (#1347, #1561) : la reprise dure au plus la fenêtre de [ReconnectPolicy].
  final OnlineLink _link;
  final Duration Function()? _clock;
  final Stopwatch _watch = Stopwatch()..start();
  StreamSubscription<bool>? _linkSub;
  Timer? _retry;

  /// Minuteur de tour (15 s) : à zéro, un coup au hasard est joué à la place du joueur.
  final Random _random;
  Timer? _turnTimer;
  Timer? _ticker;
  Duration? _turnEndsAt;
  int _lastSeconds = -1;

  /// Récapitulatif de manche en ligne (#1844, #1845) : manche affichée, secondes restantes
  /// avant l'accord automatique (null une fois l'accord donné), et accords reçus de la salle.
  int? _countdownRound;
  int? _roundLeft;
  Timer? _roundTicker;
  StreamSubscription<Set<String>>? _ackSub;

  /// Vrai dès que cet appareil a envoyé son accord pour la manche affichée.
  bool _roundSent = false;

  /// Secondes restantes pour le tour en cours, ou null quand la partie est finie.
  int? get turnSecondsLeft {
    final end = _turnEndsAt;
    if (end == null) return null;
    return secondsUntil(end - _now);
  }

  /// Vrai quand c'est à cet appareil de jouer (repère de la salle).
  bool get isMyTurn => match.state.turn == match.seats[match.myUid];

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

  /// Manche suivante, une fois distribuée (accords des deux joueurs, #1844). Null tant qu'elle
  /// attend, et si la partie est finie.
  @override
  ChkobbaState? nextRoundState(ChkobbaState finished) =>
      match.state.winner == null && !match.awaitingNextRound
          ? _viewOf(match.state)
          : null;

  /// OK du récapitulatif (#1844) : en ligne, c'est l'accord de cet appareil. La manche suivante
  /// part quand les deux joueurs l'ont donné. Fin de partie : écran final, comme avant.
  @override
  void continueAfterRound() {
    if (match.state.winner != null) {
      super.continueAfterRound();
      return;
    }
    _acknowledgeRound();
  }

  /// Libellé du bouton OK pendant le récapitulatif en ligne, avec le compte à rebours (#1845).
  @override
  String? get roundContinueLabel {
    if (_countdownRound == null) return null;
    final left = _roundLeft;
    return left == null ? 'OK' : 'OK ($left)';
  }

  /// Fin de manche dans le repère de cet appareil (#1614).
  ChkobbaRoundScore _viewRound(ChkobbaRoundScore roomRound) =>
      _flipped ? flipRoundScore(roomRound) : roomRound;

  bool _forfeitShown = false;

  /// Vrai dès qu'un gagnant est connu (fin de partie normale ou forfait).
  bool get gameOver => match.state.winner != null;

  /// La salle annonce un forfait (#1688) : la partie est finie, avec le gagnant
  /// désigné, et l'écran de fin est affiché comme pour une fin de partie normale.
  /// Ne s'applique qu'une fois. Renvoie vrai si le forfait vient d'être appliqué.
  bool onForfeit(String winnerUid) {
    if (_forfeitShown || _disposed || match.state.winner != null) return false;
    final winner = match.seats[winnerUid];
    if (winner == null) return false;
    _forfeitShown = true;
    _turnTimer?.cancel();
    _ticker?.cancel();
    _turnEndsAt = null;
    match.state = match.state.copyWith(winner: winner);
    _recordOnlineEnd();
    initBoard(_viewOf(match.state));
    final ended = ChkobbaRoundScore(
      state: match.state,
      points: const {Player.player: [], Player.opponent: []},
    );
    showRoundSummary(_viewRound(ended));
    return true;
  }

  /// L'adversaire joue par la salle : rien à programmer localement.
  @override
  void scheduleOpponentTurn() {}

  /// La carte sélectionnée n'est pas montrée à l'adversaire : il ne voit que la carte jouée (#1842).
  @override
  void onManualChoice(String? cardId) {}

  /// Révélation de l'adversaire : sa carte est montrée dans sa main, comme au solo.
  /// Une révélation périmée (autre coup, ou la nôtre) n'est pas montrée.
  void _onReveal(RevealRecord? reveal) {
    final cardId = reveal?.cardId;
    final live = reveal != null &&
        reveal.playerId != match.myUid &&
        reveal.index == match.applied &&
        !isMyTurn;
    opponentChoiceId = live ? cardId : null;
    notifyListeners();
  }

  @override
  void commitPlayerMove(String cardId, List<String>? chosenIds) {
    unawaited(match.reveal(null).catchError((_) {}));
    final sent = match.play(cardId, chosenIds ?? const <String>[]);
    unawaited(sent.then<void>(_onSent, onError: _onSendError));
  }

  void _onSent(MoveRejection? rejection) {
    if (rejection != null) showFeedback(rejectionText(rejection));
  }

  /// Le coup n'a pas été écrit : l'écran revient à l'état de la salle (#1676).
  void _onSendError(Object error, StackTrace stack) {
    initBoard(_viewOf(match.state));
    notifyListeners();
    showFeedback('Coup non envoyé, réessaie');
  }

  /// Un coup vient d'être appliqué à la salle : le nôtre (après envoi) ou celui de l'autre.
  /// Le coup adverse attend son temps de lecture ; le nôtre suit la file sans délai (#1677).
  bool _onlineRecorded = false;

  /// Enregistre la partie en ligne une seule fois, à la fin (#2055).
  void _recordOnlineEnd() {
    if (_onlineRecorded || match.state.winner == null) return;
    _onlineRecorded = true;
    recordGameEnd(chkobbaOnlineRecord(
      myUid: match.myUid,
      seats: match.seats,
      winner: match.state.winner,
      scores: match.state.scores,
      at: DateTime.now(),
    ));
  }

  void _onMatchMove(
    Player roomWho,
    String cardId,
    ChkobbaMoveResult roomResult,
  ) {
    _recordOnlineEnd();
    // Lu tout de suite : le coup suivant de la salle peut changer ces indicateurs.
    final dealt = match.lastDealt;
    final round = match.lastRound;
    final auto = match.lastMoveAuto;
    void show() => _show(roomWho, cardId, roomResult,
        dealt: dealt, round: round, auto: auto);

    final mine = roomWho == match.seats[match.myUid];
    final wait = mine ? Duration.zero : opponentMoveDelay;
    if (_queued == 0 && wait == Duration.zero && !motionBusy) {
      show();
      return;
    }
    _queued++;
    _queue = _queue
        .then((_) => Future<void>.delayed(wait))
        .then((_) => _waitForMotion())
        .then((_) {
      _queued--;
      if (!_disposed) show();
    });
  }

  /// Attend la fin des animations en cours, comme le solo qui attend avant de jouer (#1678).
  Future<void> _waitForMotion() async {
    while (motionBusy && !_disposed) {
      await Future<void>.delayed(_motionPollInterval);
    }
  }

  void _show(
    Player roomWho,
    String cardId,
    ChkobbaMoveResult roomResult, {
    required bool dealt,
    required ChkobbaRoundScore? round,
    required bool auto,
  }) {
    if (dealt) {
      // Redonne décidée par la salle : même son et même animation sur les deux appareils.
      // Posée avant le coup : l'écran la consomme pendant la mise à jour. Posée après, elle
      // resterait en attente et serait rejouée au retour arrière d'un coup non envoyé (#1689).
      Sounds.playDeal(6);
      markDealt();
    }
    commitMove(_viewPlayer(roomWho), cardId, _viewResult(roomResult));
    if (round != null) {
      showRoundSummary(_viewRound(round));
      if (round.state.winner == null && match.awaitingNextRound) {
        _openRoundSummary(round.state.round);
      }
    }
    if (auto) {
      // Sur les deux appareils : même son et même message, selon la place de chacun.
      Sounds.play(Sfx.pass);
      final mine = roomWho == match.seats[match.myUid];
      showFeedback(mine ? t('chkAutoPlayMine') : t('chkAutoPlayOpp'));
    }
    _startTurnClock();
  }

  /// Repart à 15 secondes à chaque coup (local ou reçu) ; plus rien quand la partie est finie.
  void _startTurnClock() {
    _turnTimer?.cancel();
    _ticker?.cancel();
    _lastSeconds = -1;
    // Pas de minuteur pendant le récapitulatif : la main est vide jusqu'à la donne (#1844).
    if (match.state.winner != null || match.awaitingNextRound) {
      _turnEndsAt = null;
      return;
    }
    _turnEndsAt = _now + chkobbaTurnLimit;
    _turnTimer = Timer(chkobbaTurnLimit, _onTurnExpired);
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _onTick());
  }

  /// Signal sonore à 3 secondes restantes, puis mise à jour de l'affichage.
  void _onTick() {
    final left = turnSecondsLeft ?? 0;
    if (left == chkobbaWarningSeconds && _lastSeconds != left) {
      Sounds.play(Sfx.uiClick);
      // Alerte dans la main, pour le seul joueur qui doit jouer (#2319).
      if (isMyTurn) GameHaptics.play(Haptic.turn);
    }
    _lastSeconds = left;
    notifyListeners();
  }

  /// Temps écoulé : seul l'appareil du joueur en retard joue le coup automatique,
  /// pour qu'un seul coup soit écrit dans la salle.
  void _onTurnExpired() {
    if (!isMyTurn || match.state.winner != null) return;
    final sent = match.playAuto(_random);
    unawaited(sent.then<void>(_onSent, onError: _onSendError));
  }

  /// Ouvre le récapitulatif d'une manche finie : 10 secondes, puis accord automatique (#1845).
  /// Les accords de la salle sont écoutés pour cette manche seulement (#1844).
  void _openRoundSummary(int round) {
    _stopRoundTicker();
    _ackSub?.cancel();
    _countdownRound = round;
    _roundSent = false;
    _roundLeft = kRoundSummarySeconds;
    _ackSub = match.watchRoundAcks(round)?.listen(
          _onRoundAcks,
          onError: (Object error) => debugPrint('Accords de manche ($error)'),
        );
    _roundTicker = Timer.periodic(
      const Duration(seconds: 1),
      (_) => _onRoundTick(),
    );
    notifyListeners();
  }

  /// Une seconde de moins sur le récapitulatif ; à zéro, l'accord part seul.
  void _onRoundTick() {
    final left = (_roundLeft ?? 0) - 1;
    _roundLeft = left;
    if (left <= 0) {
      _acknowledgeRound();
      return;
    }
    notifyListeners();
  }

  /// OK ou fin du compte à rebours : cet appareil accepte la fin de manche (#1844).
  /// Sans salle d'accords (tests), la manche suivante part tout de suite.
  void _acknowledgeRound() {
    final round = _countdownRound;
    if (round == null || !match.awaitingNextRound || _roundSent) return;
    _roundSent = true;
    _stopRoundTicker();
    if (match.acks == null) {
      match.advanceRound();
      return;
    }
    notifyListeners();
    unawaited(match.acknowledgeRound(round).catchError(_onAckError));
  }

  /// Accord non envoyé : le récapitulatif reste ouvert, OK peut être retenté (#1844).
  void _onAckError(Object error) {
    debugPrint('Accord de manche non envoyé ($error)');
    _roundSent = false;
    showFeedback('Accord non envoyé, réessaie');
  }

  /// Accords reçus de la salle : quand les deux joueurs ont accepté, la manche suivante part (#1844).
  void _onRoundAcks(Set<String> uids) {
    if (!match.awaitingNextRound) return;
    if (match.seats.keys.every((uid) => uids.contains(uid))) {
      match.advanceRound();
    }
  }

  /// Fin du récapitulatif : la manche suivante est là, on ferme l'écran de manche et on
  /// anime la donne (#1844). Appelée par le modèle au moment de la distribution.
  void _closeSummaryForNextRound() {
    _stopRoundTicker();
    _ackSub?.cancel();
    _ackSub = null;
    _countdownRound = null;
    _roundSent = false;
    // La donne est animée seulement si le récapitulatif était affiché.
    if (roundSummary != null) markDealt();
    super.continueAfterRound();
    _startTurnClock();
  }

  void _stopRoundTicker() {
    _roundTicker?.cancel();
    _roundTicker = null;
    _roundLeft = null;
  }

  @override
  void dispose() {
    _disposed = true;
    _sub?.cancel();
    _revealSub?.cancel();
    _linkSub?.cancel();
    _retry?.cancel();
    _turnTimer?.cancel();
    _ticker?.cancel();
    _stopRoundTicker();
    _ackSub?.cancel();
    match.onMove = null;
    match.onRoundAdvanced = null;
    super.dispose();
  }
}
