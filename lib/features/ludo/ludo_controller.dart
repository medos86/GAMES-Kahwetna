import '../../core/services/persistent_game_controller.dart';

import 'dart:async';

import '../../core/audio/sounds.dart';
import '../../core/feedback/haptics.dart';
import '../../game/common.dart';
import '../../game/ludo.dart';
import 'ludo_layout.dart';

/// Couleurs humaines dans l'ordre du source : les N premières sont jouées par l'humain.
/// Plateau complet : les 4 coins et colonnes d'arrivée restent affichés (#2171),
/// même quand la partie compte moins de joueurs.
List<LudoColor> ludoBoardColors() => LudoColor.values;

const ludoHumanOrder = [
  LudoColor.blue,
  LudoColor.red,
  LudoColor.green,
  LudoColor.yellow,
];

/// Délai de l'IA quand la fin de partie est accélérée (#387).
const ludoFastAiDelay = Duration(milliseconds: 150);

/// Pause après un lancer sans coup possible (ou trois 6) : le dé secoue la tête
/// « non » et le tour ne passe qu'ensuite, pour que le joueur comprenne (#855).
const ludoNoMoveHold = Duration(milliseconds: 1500);

/// Durée du lancer 3D du dé (ludo_die_3d) : aucun pion n'est jouable ni le dé relançable
/// avant qu'il soit posé (calée sur `dice.wav`, #998).
const Duration kLudoDieRollDuration = Duration(milliseconds: 1090);

/// Délai avant qu'un pion unique jouable avance seul (#388).
const ludoAutoMoveDelay = Duration(milliseconds: 700);

/// Délai d'un tour de l'IA : même tempo pour tous les niveaux, celui du facile.
/// 1100 ms dépasse la durée du dé 3D, donc l'IA ne joue pas pendant que le dé tourne.
Duration ludoRollDelay(AiLevel level) => const Duration(milliseconds: 1100);

/// État et actions d'une partie de Ludo (logique de LudoGameScreen.tsx).
/// Les règles restent dans lib/game/ludo.dart ; ce contrôleur ne fait que
/// programmer les tours de l'IA, comme le useEffect du source.
class LudoController extends PersistentGameController {
  LudoController({
    required this.playerCount,
    this.seatCount = 4,
    required this.difficulty,
    RandomDouble? random,
    super.store,
  })  : _random = random,
        _game = newLudoGame(
          LudoColor.blue,
          ludoHumanOrder.take(seatCount).toList(),
        ),
        super(gameKey: 'ludo');

  /// Nombre de joueurs humains (1 à 4).
  final int playerCount;

  /// Places au total (2 à 4) : les couleurs au-delà ne sont pas jouées.
  final int seatCount;

  /// Couleurs présentes dans la partie, dans l'ordre des tours.
  List<LudoColor> get seats => ludoHumanOrder.take(seatCount).toList();
  final AiLevel difficulty;
  final RandomDouble? _random;

  LudoState _game;
  Timer? _timer;
  bool _disposed = false;

  /// Animation du dernier coup en cours : personne ne lance ni ne joue (#778).
  Timer? _settleTimer;
  bool get _settling => _settleTimer != null;

  LudoState get game => _game;

  /// Joueur dont le tour est affiché : pendant la pause « non », c'est encore celui qui a lancé.
  LudoColor? _holdColor;
  LudoColor get shownTurn => _holdColor ?? _game.turn;

  /// Joueur qui a lancé sans coup possible, pendant la pause ; null sinon.
  LudoColor? get refusedColor => _holdColor;

  /// Attente (ms) avant la galipette de la victime du dernier coup : l'attaquant arrive d'abord (#882).
  int _victimDelayMs = 0;
  int get victimDelayMs => _victimDelayMs;

  /// Son de capture, joué au départ de la galipette de la victime (#882).
  Timer? _captureSfxTimer;

  List<LudoColor> get humans => seats.take(playerCount).toList();

  /// Une seule personne jouant : on affiche « Toi » au lieu de « Bleu ».
  bool get solo => humans.length == 1;

  bool get humanTurn => humans.contains(_game.turn);

  /// Fin affichée seulement quand le dernier pion est arrivé (#1089) :
  /// le phase « end » est posé dès le calcul du coup, avant l'animation.
  bool get roundOver =>
      _game.phase == LudoPhase.end &&
      !_settling &&
      (_revealDone || !humansDone);

  /// Tous les joueurs humains sont arrivés : l'IA finit seule (#387).
  bool get humansDone =>
      humans.every((color) => _game.rankings.contains(color));

  /// Délai après l'arrivée du dernier pion humain : ses pions dorent, puis l'écran s'ouvre (#1332).
  static const Duration ludoRevealDelay = Duration(seconds: 3);

  Timer? _revealTimer;

  /// Un humain est arrivé en dernier : la fin attend l'animation puis [ludoRevealDelay].
  bool _revealArmed = false;

  /// Le délai est écoulé : l'écran de choix (ou de fin) peut s'afficher, et ne disparaît plus.
  bool _revealDone = false;

  /// Pions des humains arrivés dorés pendant l'attente.
  bool get goldenFinish => _revealArmed && !_revealDone;

  /// Proposer le choix « finir la partie » ou « voir la fin » (#1332 : ouvert une seule fois).
  bool get choiceOpen =>
      _revealDone && _game.phase != LudoPhase.end && !_choiceMade;

  bool _choiceMade = false;
  bool _fastAi = false;

  /// Arme le délai qui mène à l'écran de fin, une seule fois par partie.
  void _armReveal(int settleMs) {
    if (_revealArmed || _revealDone) return;
    _revealArmed = true;
    _revealTimer?.cancel();
    _revealTimer = Timer(
      Duration(milliseconds: settleMs) + ludoRevealDelay,
      () {
        _revealTimer = null;
        _revealDone = true;
        notifyListeners();
      },
    );
  }

  /// L'IA enchaîne vite jusqu'à la fin (#387).
  void finishGame() {
    _choiceMade = true;
    _fastAi = true;
    _reschedule();
    notifyListeners();
  }

  /// Regarder la fin : l'IA finit sa marche à vitesse normale, et le menu
  /// de fin n'apparaît qu'une fois la dernière arrivée jouée.
  void showEnd() {
    _choiceMade = true;
    _fastAi = false;
    _reschedule();
    notifyListeners();
  }

  /// Pions jouables au tour de l'humain.
  Set<String> get legalIds {
    if (!humanTurn || _settling) return const <String>{};
    return legalTokenIds(_game).toSet();
  }

  bool get canRoll => humanTurn && !_settling && _game.phase == LudoPhase.roll;

  /// Le joueur lance le dé.
  void roll() {
    if (_settling) return;
    final next = rollDice(_game, _random);
    if (!identical(next, _game)) Sounds.play(Sfx.dice);
    _setGame(next);
  }

  /// Le joueur touche un pion (sans effet si le coup n'est pas légal).
  void tapToken(String tokenId) {
    if (_settling) return;
    final next = moveToken(_game, tokenId);
    _setGame(next);
  }

  /// Nouvelle partie, mêmes joueurs et niveau.
  void restart() {
    _settleTimer?.cancel();
    _settleTimer = null;
    _revealTimer?.cancel();
    _revealTimer = null;
    _revealArmed = false;
    _revealDone = false;
    _captureSfxTimer?.cancel();
    _captureSfxTimer = null;
    _holdColor = null;
    _choiceMade = false;
    _fastAi = false;
    _lastFaces.clear();
    _setGame(newLudoGame(LudoColor.blue, seats));
  }

  /// Dernière face obtenue par chaque couleur : son dé la garde affichée (pas de retour à 5).
  final Map<LudoColor, int> _lastFaces = {};

  /// Face à afficher pour le dé de [color] : sa dernière valeur, null avant son premier lancer.
  int? lastFaceOf(LudoColor color) => _lastFaces[color];

  void _setGame(LudoState next) {
    if (identical(next, _game)) return;
    final humansWereDone = humansDone;
    if (next.dice != null &&
        next.diceOwner != null &&
        next.rollId != _game.rollId) {
      _lastFaces[next.diceOwner!] = next.dice!;
    }
    final sfx = ludoMoveSfx(_game, next);
    if (sfx != null) Sounds.play(sfx);
    final haptic = ludoMoveHaptic(_game, next, humans);
    if (haptic != null) GameHaptics.play(haptic);
    _victimDelayMs = ludoVictimDelayFor(_game.tokens, next.tokens);
    if (next.note is CapturedNote) {
      _captureSfxTimer?.cancel();
      final buzz = ludoCaptureHaptic(next.note! as CapturedNote, humans);
      _captureSfxTimer = Timer(
        Duration(milliseconds: _victimDelayMs),
        () {
          Sounds.play(Sfx.capture);
          if (buzz != null) GameHaptics.play(buzz);
        },
      );
    }
    final settle = ludoMoveSettleMs(_game.tokens, next.tokens);
    final refused = next.note is NoMoveNote || next.note is ThreeSixesNote;
    final freshRoll = next.rollId != _game.rollId && next.diceOwner != null;
    _game = next;
    if (!humansWereDone && humansDone) _armReveal(settle);
    if (settle > 0) {
      _settleTimer?.cancel();
      _settleTimer = Timer(Duration(milliseconds: settle), _endSettle);
    } else if (refused && freshRoll) {
      // Lancer sans coup : le dé dit « non » et le tour reste à ce joueur un instant (#855).
      Sounds.play(Sfx.pass);
      _holdColor = next.diceOwner;
      _settleTimer?.cancel();
      _settleTimer = Timer(ludoNoMoveHold, _endSettle);
    } else if (freshRoll && humans.contains(next.diceOwner)) {
      // Le dé de l'humain roule encore : pions non jouables et pas de relance avant qu'il soit posé.
      _settleTimer?.cancel();
      _settleTimer = Timer(kLudoDieRollDuration, _endSettle);
    }
    _reschedule();
    notifyListeners();
  }

  /// Fin de l'animation du coup : le tour suivant peut enfin démarrer.
  void _endSettle() {
    _settleTimer = null;
    _holdColor = null;
    _reschedule();
    notifyListeners();
  }

  /// Une seule action programmée à la fois, reprogrammée après chaque changement.
  void _reschedule() {
    _timer?.cancel();
    _timer = null;
    if (_disposed || _settling) return;
    if (humanTurn) {
      // Un seul pion jouable : il avance tout seul après un court instant (#388).
      if (_game.phase != LudoPhase.move || legalIds.length != 1) return;
      final tokenId = legalIds.first;
      _timer = Timer(ludoAutoMoveDelay, () => tapToken(tokenId));
      return;
    }
    final aiTurn =
        _game.phase == LudoPhase.roll || _game.phase == LudoPhase.move;
    if (!aiTurn) return;

    final delay = _fastAi ? ludoFastAiDelay : ludoRollDelay(difficulty);
    _timer = Timer(delay, () {
      if (_game.phase == LudoPhase.roll) {
        _setGame(rollDice(_game, _random, difficulty));
        return;
      }
      final tokenId = chooseMove(_game, difficulty, _random);
      if (tokenId != null) _setGame(moveToken(_game, tokenId));
    });
  }

  @override
  Map<String, dynamic>? snapshot() =>
      _game.phase == LudoPhase.end ? null : _game.toJson();

  @override
  void applySnapshot(Map<String, dynamic> json) {
    _game = LudoState.fromJson(json);
    if (humansDone && _game.phase != LudoPhase.end) _armReveal(0);
  }

  @override
  void startFresh() => _reschedule();

  @override
  void newGame() => restart();

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    _timer = null;
    _settleTimer?.cancel();
    _settleTimer = null;
    _revealTimer?.cancel();
    _revealTimer = null;
    _captureSfxTimer?.cancel();
    _captureSfxTimer = null;
    super.dispose();
  }
}

/// Son d'un coup de Ludo (issue #794) : pion joué, entrée maison, sinon pas de pion.
/// Une capture joue d'abord le pion qui avance ; le son de capture part avec la galipette (#882).
/// Null si aucun pion n'a bougé (lancer de dé seul, tour passé).
Sfx? ludoMoveSfx(LudoState before, LudoState after) {
  if (!_anyTokenMoved(before.tokens, after.tokens)) return null;
  final note = after.note;
  if (note is FinishedNote) return Sfx.pawnHome;
  return Sfx.pawnMove;
}

bool _anyTokenMoved(List<Token> before, List<Token> after) {
  final oldProgress = {for (final t in before) t.id: t.progress};
  return after.any((t) => oldProgress[t.id] != t.progress);
}

/// Vibration d'un coup (#2317), pour les joueurs humains seulement : premier arrivé,
/// couleur terminée, puis lancer du dé (6, sans coup, ou simple).
Haptic? ludoMoveHaptic(
  LudoState before,
  LudoState after,
  List<LudoColor> humans,
) {
  if (before.rankings.isEmpty && after.rankings.isNotEmpty) {
    return humans.contains(after.rankings.first) ? Haptic.win : Haptic.lose;
  }
  final note = after.note;
  if (note is FinishedNote &&
      !identical(note, before.note) &&
      humans.contains(note.color)) {
    return Haptic.special;
  }
  if (after.rollId == before.rollId || !humans.contains(after.diceOwner)) {
    return null;
  }
  if (note is NoMoveNote || note is ThreeSixesNote) return Haptic.invalid;
  return after.dice == 6 ? Haptic.turn : Haptic.place;
}

/// Vibration d'une capture : fête pour le captureur humain, coup dur pour la victime.
Haptic? ludoCaptureHaptic(CapturedNote note, List<LudoColor> humans) {
  if (humans.contains(note.color)) return Haptic.special;
  return note.victims.any(humans.contains) ? Haptic.lose : null;
}
