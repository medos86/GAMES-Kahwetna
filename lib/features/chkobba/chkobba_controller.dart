import '../../core/services/persistent_game_controller.dart';

import 'dart:async';

import '../../core/audio/sounds.dart';
import '../../core/feedback/capture_feedback.dart';
import '../../core/services/reaction_stickers.dart';
import '../../game/chkobba.dart';
import '../../game/chkobba_showcase.dart';
import '../../game/common.dart';

/// Nom d'une carte en français : « 7 de bâtons ».
String chkobbaCardLabel(ChkobbaCard c) {
  const suits = {
    ChkobbaSuit.deniers: 'deniers',
    ChkobbaSuit.coupes: 'coupes',
    ChkobbaSuit.epees: 'épées',
    ChkobbaSuit.batons: 'bâtons',
  };
  return '${c.rank} de ${suits[c.suit]}';
}

/// Phrase qui explique un coup normal : pose, ou prise avec la somme des cartes prises.
String describeMove(
  ChkobbaCard card,
  List<ChkobbaCard> captured, {
  required bool byPlayer,
}) {
  final who = byPlayer ? 'Tu' : 'L\'adversaire';
  final name = chkobbaCardLabel(card);
  if (captured.isEmpty) {
    return '$who ${byPlayer ? 'poses' : 'pose'} le $name';
  }
  final sum = captured.map((c) => c.rank).join(' + ');
  return '$who ${byPlayer ? 'prends' : 'prend'} avec le $name : $sum';
}

/// Mode de jeu du joueur : automatique (un clic = meilleure prise) ou manuel (il choisit les cartes).
enum ChkobbaMode { automatique, manuel }

/// Choix de capture en attente quand une carte peut prendre plusieurs combinaisons.
class PendingCapture {
  const PendingCapture(this.cardId, this.options);

  final String cardId;
  final List<List<ChkobbaCard>> options;
}

/// État et actions d'une partie de Chkobba (logique de GameScreen.tsx).
/// Les règles restent dans lib/game/chkobba.dart ; ce contrôleur gère les délais et la séquence des tours.
/// Emplacement fixe de chaque carte du tapis. Une carte garde son emplacement tant qu'elle est sur la table ;
/// une carte nouvelle prend le plus petit emplacement libre ; un emplacement libéré est réutilisable.
Map<String, int> assignTableSlots(Map<String, int> previous, List<String> ids) {
  final present = ids.toSet();
  final slots = <String, int>{
    for (final entry in previous.entries)
      if (present.contains(entry.key)) entry.key: entry.value,
  };
  final taken = slots.values.toSet();
  var next = 0;
  for (final id in ids) {
    if (slots.containsKey(id)) continue;
    while (taken.contains(next)) {
      next++;
    }
    slots[id] = next;
    taken.add(next);
  }
  return slots;
}

class ChkobbaController extends PersistentGameController {
  ChkobbaController({
    required this.targetScore,
    required this.level,
    this.mode = ChkobbaMode.automatique,
    RandomDouble? random,
    ChkobbaState? initialState,
    super.store,
  })  : _random = random,
        _game =
            initialState ?? newMatch(targetScore: targetScore, random: random),
        super(gameKey: 'chkobba');

  final int targetScore;
  final ChkobbaAiLevel level;
  final ChkobbaMode mode;
  final RandomDouble? _random;

  String? _manualCardId;
  final Set<String> _manualTableIds = {};
  String? _feedback;
  bool _missedFlash = false;
  Timer? _missedTimer;
  // Mode manuel : prise ratée (#1181) — cartes en rouge pendant 1 s avant le transfert.
  bool _resolvingMiss = false;
  String? _missedCardId;
  Set<String> _missedTableIds = {};
  // Clignotement façon ambulance : rouge allumé puis éteint, sans fin.
  static const missedBlinkInterval = Duration(milliseconds: 150);
  static const missedBlinkToggles = 8;
  bool _missedLit = false;
  // Combinaison valide : check vert pendant un bref instant avant la prise (#1209).
  bool _validCombo = false;
  Timer? _validTimer;
  static const validDuration = Duration(milliseconds: 600);

  /// Vrai pendant le bref instant où la combinaison est valide, avant la prise.
  bool get validCombo => _validCombo;

  /// Vrai pendant ~1 s après une prise ratée : les cartes concernées clignotent en rouge.
  bool get missedFlash => _missedFlash;

  /// Vrai quand l'anneau rouge est allumé pendant le clignotement d'une prise ratée.
  bool get missedRingOn => _missedLit;

  /// Carte jetée lors d'une prise ratée (rouge pendant la séquence), ou null.
  String? get missedCardId => _missedCardId;

  /// Cartes du tapis à récupérer lors d'une prise ratée (rouge pendant la séquence).
  Set<String> get missedTableIds => Set.unmodifiable(_missedTableIds);

  /// Carte de la main choisie en mode manuel, ou null.
  String? get manualCardId => _manualCardId;

  /// Cartes du tapis sélectionnées en mode manuel.
  Set<String> get manualTableIds => Set.unmodifiable(_manualTableIds);

  /// Message du dernier coup manuel (ex. prise ratée), ou null.
  String? get feedback => _feedback;

  /// Somme des cartes du tapis sélectionnées.
  int get manualSum {
    var sum = 0;
    for (final c in _game.table) {
      if (_manualTableIds.contains(c.id)) sum += c.rank;
    }
    return sum;
  }

  ChkobbaState _game;
  ChkobbaRoundScore? _roundSummary;

  /// Manches terminées de la partie en cours, dans l'ordre (#1085). Vidé par une nouvelle partie.
  final List<ChkobbaRoundScore> _history = [];

  /// Durée d'affichage de la bannière « 7AYA ! » : courte pour ne pas masquer le plateau (#364).
  static const hayaDuration = Duration(milliseconds: 1000);

  Player? _hayaBy;

  /// Qui vient de faire une Chkobba (table vidée hors dernier coup) : bannière au centre du tapis (#176).
  Player? _chkobbaBy;
  Timer? _chkobbaTimer;

  /// Cartes qui ont fait les Chkobba de chaque joueur, gardées sous son tas (#594, #626). Vidées à chaque manche.
  final Map<Player, List<ChkobbaCard>> _chkobbaCards = {};
  String? _opponentChoice;

  /// Décision de l'adversaire : prend-il une prise s'il en a une (facile seulement).
  bool _opponentCaptures = true;
  PendingCapture? _pendingCapture;

  Timer? _timer;
  Timer? _hayaTimer;

  /// Célébration plein tapis (#1189) : durée d'affichage.
  static const showcaseDuration = shortShowcaseLifetime;
  Timer? _showcaseTimer;
  ChkobbaShowcase? _showcase;

  /// Célébration affichée en ce moment, ou null.
  ChkobbaShowcase? get showcase => _showcase;

  ChkobbaState get game => _game;

  Map<String, int> _tableSlots = {};

  /// Emplacements des cartes du tapis, stables d'un coup à l'autre.
  Map<String, int> tableSlots() {
    _tableSlots = assignTableSlots(_tableSlots, [
      for (final card in _game.table) card.id,
    ]);
    return Map.unmodifiable(_tableSlots);
  }

  ChkobbaRoundScore? get roundSummary => _roundSummary;
  List<ChkobbaRoundScore> get roundHistory => List.unmodifiable(_history);
  Player? get hayaBy => _hayaBy;

  Player? get chkobbaBy => _chkobbaBy;

  /// Carte de Chkobba posée sous le tas de [p], ou null (#594).
  ChkobbaCard? chkobbaCardOf(Player p) {
    final cards = _chkobbaCards[p];
    return cards == null || cards.isEmpty ? null : cards.last;
  }

  /// Toutes les cartes de Chkobba de [p], dans l'ordre où elles ont été faites (#626).
  List<ChkobbaCard> chkobbaCardsOf(Player p) =>
      List.unmodifiable(_chkobbaCards[p] ?? const <ChkobbaCard>[]);
  PendingCapture? get pendingCapture => _pendingCapture;

  /// Carte que l'adversaire a montrée et va jouer (phase 1 terminée).
  String? get revealedCardId {
    final id = _opponentChoice;
    if (id == null) return null;
    return _game.hands[Player.opponent]!.any((c) => c.id == id) ? id : null;
  }

  bool get isOpponentThinking =>
      _game.winner == null &&
      _game.turn == Player.opponent &&
      _game.hands[Player.opponent]!.isNotEmpty;

  /// Le joueur clique sur une de ses cartes.
  void tapPlayerCard(String cardId) {
    if (_game.winner != null || _game.turn != Player.player) return;
    _feedback = null;
    if (mode == ChkobbaMode.manuel) {
      if (_resolvingMiss || _validCombo) return;
      if (_manualCardId == cardId) {
        // Deuxième tap sur la carte choisie : elle est jetée (#1209).
        if (_manualTableIds.isEmpty) {
          validateManual();
          return;
        }
        // Des cartes du tapis sont sélectionnées : ce tap les désélectionne seulement.
        _manualTableIds.clear();
        notifyListeners();
        return;
      }
      _manualCardId = cardId;
      _manualTableIds.clear();
      notifyListeners();
      return;
    }
    final options = getCaptureOptions(_game, Player.player, cardId);
    if (options.length > 1) {
      _pendingCapture = PendingCapture(cardId, options);
      notifyListeners();
      return;
    }
    _playPlayerCard(cardId);
  }

  /// Mode manuel : ajoute ou retire une carte du tapis de la sélection (si une carte de la main est choisie).
  void tapTableCard(String tableId) {
    if (mode != ChkobbaMode.manuel || _manualCardId == null) return;
    if (_game.winner != null || _game.turn != Player.player) return;
    if (!_game.table.any((c) => c.id == tableId)) return;
    if (_resolvingMiss || _validCombo) return;
    if (!_manualTableIds.remove(tableId)) _manualTableIds.add(tableId);
    _feedback = null;
    // Prise légale (SCOBA) : elle part dès que la sélection est complète, sans bouton (#1178).
    final card = _game.hands[Player.player]!.where(
      (c) => c.id == _manualCardId,
    );
    if (card.isNotEmpty &&
        isLegalManualCapture(
          _game.table,
          card.first.rank,
          _manualTableIds.toList(),
        )) {
      _startValidation();
      return;
    }
    notifyListeners();
  }

  /// Combinaison valide : le check vert s'affiche un bref instant, puis la prise part (#1209).
  void _startValidation() {
    _validCombo = true;
    _validTimer?.cancel();
    notifyListeners();
    _validTimer = Timer(validDuration, () {
      _validCombo = false;
      validateManual();
    });
  }

  /// Mode manuel : valide la sélection. Prise légale = ramassage ; sinon prise ratée
  /// (la carte part à l'adversaire). Sans carte du tapis choisie, c'est une pose.
  void validateManual() {
    final cardId = _manualCardId;
    if (cardId == null) return;
    if (_game.winner != null || _game.turn != Player.player) return;
    final result = playManual(
      _game,
      Player.player,
      cardId,
      _manualTableIds.toList(),
    );
    _manualCardId = null;
    _manualTableIds.clear();
    const missedText = 'Prise ratée : carte capturée par l\'adversaire';
    final card = _game.hands[Player.player]!.where((c) => c.id == cardId);
    _feedback = null;
    if (result.missed) {
      _feedback = missedText;
    } else if (card.isNotEmpty) {
      _feedback = describeMove(card.first, result.captured, byPlayer: true);
    }
    final actor = result.missed ? Player.opponent : Player.player;
    void commit() {
      _apply(
        result.state,
        haya: result.haya ? actor : null,
        chkobba: result.chkobba ? actor : null,
        capturer: _capturerOf(_game, result.state),
        sfx: Sfx.place,
        missed: result.missed,
      );
    }

    if (result.missed) {
      // Séquence (#1181) : la carte jetée et la prise adverse clignotent en rouge 1 s,
      // puis elles partent vers l'adversaire.
      _resolvingMiss = true;
      _missedFlash = true;
      _missedCardId = cardId;
      _missedTableIds = bestCaptureIds(
        _game.table,
        card.isNotEmpty ? card.first.rank : 0,
      );
      _missedLit = true;
      notifyListeners();
      var toggles = 0;
      _missedTimer?.cancel();
      _missedTimer = Timer.periodic(missedBlinkInterval, (timer) {
        toggles++;
        _missedLit = !_missedLit;
        if (toggles < missedBlinkToggles) {
          notifyListeners();
          return;
        }
        timer.cancel();
        _resolvingMiss = false;
        _missedFlash = false;
        _missedLit = false;
        _missedCardId = null;
        _missedTableIds = {};
        commit();
      });
      return;
    }
    commit();
  }

  /// Le joueur choisit une prise parmi plusieurs.
  void choosePendingCapture(List<ChkobbaCard> option) {
    final pending = _pendingCapture;
    if (pending == null) return;
    _playPlayerCard(
      pending.cardId,
      chosenIds: option.map((c) => c.id).toList(),
    );
  }

  void cancelPendingCapture() {
    if (_pendingCapture == null) return;
    _pendingCapture = null;
    notifyListeners();
  }

  void _playPlayerCard(String cardId, {List<String>? chosenIds}) {
    final result = playCard(_game, Player.player, cardId, chosenIds: chosenIds);
    _pendingCapture = null;
    final played = _game.hands[Player.player]!.where((c) => c.id == cardId);
    if (played.isNotEmpty) {
      _feedback = describeMove(played.first, result.captured, byPlayer: true);
    }
    _apply(
      result.state,
      haya: result.haya ? Player.player : null,
      chkobba: result.chkobba ? Player.player : null,
      capturer: _capturerOf(_game, result.state),
      sfx: Sfx.place,
    );
  }

  /// Fin de manche confirmée : nouvelle manche (le donneur alterne), sauf si la partie est finie.
  void continueAfterRound() {
    final summary = _roundSummary;
    if (summary == null) return;
    final state = summary.state;
    _roundSummary = null;
    _chkobbaCards.clear();
    if (state.winner == null) {
      Sounds.playDeal(6);
      _game = dealRound(
        scores: state.scores,
        starter: other(state.starter),
        round: state.round + 1,
        targetScore: state.targetScore,
        random: _random,
      );
    }
    _opponentChoice = null;
    _update();
  }

  void startNewGame() {
    _manualCardId = null;
    _manualTableIds.clear();
    _feedback = null;
    _roundSummary = null;
    _history.clear();
    _chkobbaCards.clear();
    _pendingCapture = null;
    _opponentChoice = null;
    _game = newMatch(targetScore: targetScore, random: _random);
    _update();
  }

  /// Joueur dont la pile de prises s'est agrandie entre [before] et [after] (#788).
  static Player? _capturerOf(ChkobbaState before, ChkobbaState after) {
    for (final p in Player.values) {
      if (after.won[p]!.length > before.won[p]!.length) return p;
    }
    return null;
  }

  void _apply(
    ChkobbaState next, {
    Player? haya,
    Player? chkobba,
    Player? capturer,
    Sfx? sfx,
    bool missed = false,
  }) {
    _game = next;
    _opponentChoice = null;
    if (chkobba != null) {
      (_chkobbaCards[chkobba] ??= []).add(next.won[chkobba]!.last);
      _chkobbaBy = chkobba;
      _chkobbaTimer?.cancel();
      _chkobbaTimer = Timer(hayaDuration, () {
        _chkobbaBy = null;
        notifyListeners();
      });
    }
    if (haya != null) {
      _hayaBy = haya;
      _hayaTimer?.cancel();
      _hayaTimer = Timer(hayaDuration, () {
        _hayaBy = null;
        notifyListeners();
      });
    }
    _showShowcase(
      chkobba: chkobba != null,
      haya: haya != null,
      missed: missed,
    );
    if (sfx != null) Sounds.play(sfx);
    if (capturer != null) {
      // Retour tactile : double vibration pour Chkobba / 7AYA (#913).
      CaptureFeedback.onCapture(special: chkobba != null || haya != null);
    }
    _update();
  }

  /// Affiche la célébration après une Chkobba ou la prise du 7 de carreau (#1189).
  void _showShowcase({
    required bool chkobba,
    required bool haya,
    bool missed = false,
  }) {
    final kind = showcaseFor(chkobba: chkobba, haya: haya, missed: missed);
    if (kind == null || !reactionStickers.value) return;
    _showcase = kind;
    _showcaseTimer?.cancel();
    _showcaseTimer = Timer(kind.lifetime, () {
      _showcase = null;
      notifyListeners();
      // L'animation est finie : l'adversaire peut enfin jouer.
      _schedule();
    });
  }

  /// Notifie l'interface puis programme la prochaine étape automatique (équivalent des useEffect du source).
  void _update() {
    notifyListeners();
    _schedule();
  }

  /// Vrai depuis une redonne en cours de manche (son joué) jusqu'à sa lecture par l'écran.
  bool _dealt = false;

  /// Animations de cartes en cours (vols, arrivées sur le tas). Tant qu'il y en a, l'adversaire attend (#animations).
  int _motionCount = 0;

  /// Début d'une animation de cartes : l'adversaire ne joue pas avant [endMotion].
  void beginMotion() => _motionCount++;

  /// Fin d'une animation de cartes : si plus rien ne bouge, la suite de la partie reprend.
  void endMotion() {
    if (_motionCount > 0) _motionCount--;
    if (_motionCount == 0) _schedule();
  }

  /// Lit et réinitialise le drapeau de redonne : l'écran anime alors la distribution (#redonne).
  bool takeDeal() {
    final dealt = _dealt;
    _dealt = false;
    return dealt;
  }

  void _schedule() {
    _timer?.cancel();
    _timer = null;
    final state = _game;
    if (_roundSummary != null || state.winner != null) return;
    // Une animation en cours (célébration, prise ratée) bloque l'adversaire jusqu'à sa fin.
    if (_showcase != null) return;
    if (_motionCount > 0) return;

    // Manche épuisée : on redistribue tant que le paquet n'est pas vide, sinon on compte les points.
    if (state.hands[Player.player]!.isEmpty &&
        state.hands[Player.opponent]!.isEmpty) {
      if (state.deck.isNotEmpty) {
        _timer = Timer(const Duration(milliseconds: 1000), () {
          if (_motionCount > 0) return;
          _game = dealHands(_game);
          Sounds.playDeal(6);
          _dealt = true;
          _update();
        });
      } else {
        _timer = Timer(const Duration(milliseconds: 1500), () {
          if (_motionCount > 0) return;
          final result = scoreRound(_game);
          _game = result.state;
          _roundSummary = result;
          _history.add(result);
          if (result.state.winner != null) {
            Sounds.play(
              result.state.winner == Player.player ? Sfx.win : Sfx.lose,
            );
          }
          _update();
        });
      }
      return;
    }

    if (!isOpponentThinking) return;
    final revealed = revealedCardId;
    if (revealed == null) {
      // Phase 1 : l'adversaire choisit et montre sa carte.
      _timer = Timer(const Duration(milliseconds: 1000), () {
        if (_motionCount > 0) return;
        final move = chooseOpponentMove(_game, level, random: _random);
        _opponentChoice = move.cardId;
        _opponentCaptures = move.capture;
        notifyListeners();
        _schedule();
      });
    } else {
      // Phase 2 : il joue la carte montrée.
      _timer = Timer(const Duration(milliseconds: 1200), () {
        if (_motionCount > 0) return;
        final result = playCard(
          _game,
          Player.opponent,
          revealed,
          discardOnly: !_opponentCaptures,
        );
        final opponentCard =
            _game.hands[Player.opponent]!.firstWhere((c) => c.id == revealed);
        _feedback = describeMove(
          opponentCard,
          result.captured,
          byPlayer: false,
        );
        _apply(
          result.state,
          haya: result.haya ? Player.opponent : null,
          chkobba: result.chkobba ? Player.opponent : null,
          capturer: _capturerOf(_game, result.state),
          sfx: Sfx.place,
        );
      });
    }
  }

  @override
  Map<String, dynamic>? snapshot() =>
      _game.winner != null ? null : _game.toJson();

  @override
  void applySnapshot(Map<String, dynamic> json) =>
      _game = ChkobbaState.fromJson(json);

  @override
  void startFresh() => _schedule();

  @override
  void newGame() => startNewGame();

  @override
  void dispose() {
    _missedTimer?.cancel();
    _timer?.cancel();
    _hayaTimer?.cancel();
    _chkobbaTimer?.cancel();
    _showcaseTimer?.cancel();
    _validTimer?.cancel();
    super.dispose();
  }
}
