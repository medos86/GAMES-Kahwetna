import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/audio/sounds.dart';
import '../../core/feedback/haptics.dart';
import '../../core/feedback/capture_feedback.dart';
import '../../core/services/reaction_stickers.dart';
import '../../game/chkobba.dart';
import '../../game/chkobba_showcase.dart';
import '../../game/common.dart';

/// Logique commune aux deux contrôleurs de Chkobba : solo (IA) et en ligne (#1570).
/// Ce qui diffère (adversaire, sauvegarde, manche suivante) passe par les méthodes abstraites.

/// Pause avant le ramassage des dernières cartes du tapis (#2250).
const Duration chkobbaSweepDelay = Duration(milliseconds: 600);
const Duration chkobbaHayaDuration = Duration(milliseconds: 1000);
const Duration chkobbaMissedBlinkInterval = Duration(milliseconds: 150);
const int chkobbaMissedBlinkToggles = 8;
const String chkobbaMissedText =
    'Prise ratée : carte capturée par l\'adversaire';

/// Mode de jeu du joueur : automatique (un clic = meilleure prise) ou manuel (il choisit les cartes).
enum ChkobbaMode { automatique, manuel }

/// Choix de capture en attente quand une carte peut prendre plusieurs combinaisons.
class PendingCapture {
  const PendingCapture(this.cardId, this.options);

  final String cardId;
  final List<List<ChkobbaCard>> options;
}

/// Nom d'une carte en français : « 7 de bâtons ».
String chkobbaCardLabel(ChkobbaCard c) {
  const suits = {
    Suit.deniers: 'deniers',
    Suit.coupes: 'coupes',
    Suit.epees: 'épées',
    Suit.batons: 'bâtons',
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

/// Partie de Chkobba vue par un contrôleur. Le plateau, les prises, les manches et les délais
/// sont ici ; la classe qui l'utilise fournit l'adversaire et la persistance.
mixin ChkobbaBoardLogic on ChangeNotifier {
  // ---- À fournir par la classe qui utilise le mixin ----

  int get targetScore;

  ChkobbaMode get mode;

  RandomDouble? get dealRandom;

  /// Nouvelle partie (même score de départ).
  ChkobbaState newGameState();

  /// Manche suivante après [finished], ou null si elle n'est pas disponible.
  ChkobbaState? nextRoundState(ChkobbaState finished);

  /// Le joueur local joue [cardId] (avec la prise [chosenIds] si elle est choisie).
  void commitPlayerMove(String cardId, List<String>? chosenIds);

  /// Le joueur local choisit une carte en mode manuel (#1616). Par défaut rien ; en ligne, la carte est montrée.
  void onManualChoice(String? cardId) {}

  /// Programme le tour de l'adversaire quand c'est à lui (IA en solo, rien en ligne).
  void scheduleOpponentTurn();

  // ---- État partagé ----

  late ChkobbaState _game;

  void initBoard(ChkobbaState state) => _game = state;

  ChkobbaState get game => _game;

  String? _manualCardId;
  final Set<String> _manualTableIds = {};
  // Prise locale (#1632) : sélection gardée jusqu'à son envol, en solo comme en ligne.
  Set<String>? _pendingLit;
  Set<String> _litCaptureIds = const {};
  String? _feedback;
  bool _missedFlash = false;
  Timer? _missedTimer;
  // Mode manuel : prise ratée (#1181) — cartes en rouge pendant 1 s avant le transfert.
  bool _resolvingMiss = false;
  String? _missedCardId;
  Set<String> _missedTableIds = {};
  // Clignotement façon ambulance : rouge allumé puis éteint, sans fin.
  bool _missedLit = false;

  ChkobbaRoundScore? _roundSummary;

  /// Manches terminées de la partie en cours, dans l'ordre (#1085). Vidé par une nouvelle partie.
  final List<ChkobbaRoundScore> _history = [];

  Player? _hayaBy;

  /// Qui vient de faire une Chkobba (table vidée hors dernier coup) : bannière au centre du tapis (#176).
  Player? _chkobbaBy;
  Timer? _chkobbaTimer;

  /// Cartes qui ont fait les Chkobba de chaque joueur, gardées sous son tas (#594, #626). Vidées à chaque manche.
  final Map<Player, List<ChkobbaCard>> _chkobbaCards = {};

  /// Carte que l'adversaire a montrée (phase 1 de son tour, solo seulement).
  String? opponentChoiceId;

  PendingCapture? _pendingCapture;

  Timer? _timer;
  Timer? _hayaTimer;

  ChkobbaShowcase? _showcase;
  Timer? _showcaseTimer;

  /// Compteur incrémenté à chaque déclenchement (#1542) : même célébration
  /// relancée = animation repartie depuis le début.
  int _showcaseSerial = 0;

  Map<String, int> _tableSlots = {};

  /// Vrai depuis une redonne en cours de manche (son joué) jusqu'à sa lecture par l'écran.
  bool _dealt = false;

  /// Animations de cartes en cours (vols, arrivées sur le tas). Tant qu'il y en a, l'adversaire attend (#animations).
  int _motionCount = 0;

  // ---- Lecture pour l'écran ----

  String? get manualCardId => _manualCardId;
  Set<String> get manualTableIds => Set.unmodifiable(_manualTableIds);

  /// Cartes de la prise locale à éclairer pendant leur envol vers le tas (#1632).
  Set<String> get litCaptureIds => _litCaptureIds;
  String? get feedback => _feedback;

  /// Vrai pendant ~1 s après une prise ratée : les cartes concernées clignotent en rouge.
  bool get missedFlash => _missedFlash;

  /// Vrai quand l'anneau rouge est allumé pendant le clignotement d'une prise ratée.
  bool get missedRingOn => _missedLit;

  /// Carte jetée lors d'une prise ratée (rouge pendant la séquence), ou null.
  String? get missedCardId => _missedCardId;

  /// Cartes du tapis à récupérer lors d'une prise ratée (rouge pendant la séquence).
  Set<String> get missedTableIds => Set.unmodifiable(_missedTableIds);

  /// Somme des cartes du tapis sélectionnées.
  int get manualSum {
    var sum = 0;
    for (final c in _game.table) {
      if (_manualTableIds.contains(c.id)) sum += c.rank;
    }
    return sum;
  }

  int get showcaseSerial => _showcaseSerial;

  /// Célébration affichée en ce moment, ou null.
  ChkobbaShowcase? get showcase => _showcase;

  /// Emplacements des cartes du tapis, stables d'un coup à l'autre.
  Map<String, int> tableSlots() {
    _tableSlots = assignTableSlots(_tableSlots, [
      for (final card in _game.table) card.id,
    ]);
    return Map.unmodifiable(_tableSlots);
  }

  ChkobbaRoundScore? get roundSummary => _roundSummary;

  /// Libellé du bouton OK du récapitulatif, avec le compte à rebours en ligne (#1845).
  /// Null : libellé par défaut (hors ligne).
  String? get roundContinueLabel => null;

  List<ChkobbaRoundScore> get roundHistory => List.unmodifiable(_history);
  Player? get hayaBy => _hayaBy;
  Player? get chkobbaBy => _chkobbaBy;
  PendingCapture? get pendingCapture => _pendingCapture;

  /// Carte de Chkobba posée sous le tas de [p], ou null (#594).
  ChkobbaCard? chkobbaCardOf(Player p) {
    final cards = _chkobbaCards[p];
    return cards == null || cards.isEmpty ? null : cards.last;
  }

  /// Toutes les cartes de Chkobba de [p], dans l'ordre où elles ont été faites (#626).
  List<ChkobbaCard> chkobbaCardsOf(Player p) =>
      List.unmodifiable(_chkobbaCards[p] ?? const <ChkobbaCard>[]);

  /// Carte que l'adversaire a montrée et va jouer (phase 1 terminée).
  String? get revealedCardId {
    final id = opponentChoiceId;
    if (id == null) return null;
    return _game.hands[Player.opponent]!.any((c) => c.id == id) ? id : null;
  }

  bool get isOpponentThinking =>
      _game.winner == null &&
      _game.turn == Player.opponent &&
      _game.hands[Player.opponent]!.isNotEmpty;

  /// Vrai pendant une animation de cartes : rien d'autre ne doit avancer.
  bool get motionBusy => _motionCount > 0;

  /// Début d'une animation de cartes : l'adversaire ne joue pas avant [endMotion].
  void beginMotion() => _motionCount++;

  /// Fin d'une animation de cartes : si plus rien ne bouge, la suite de la partie reprend.
  void endMotion() {
    if (_motionCount > 0) _motionCount--;
    if (_motionCount == 0) scheduleNext();
  }

  /// Lit et réinitialise le drapeau de redonne : l'écran anime alors la distribution (#redonne).
  bool takeDeal() {
    final dealt = _dealt;
    _dealt = false;
    return dealt;
  }

  /// Signale une redonne venue de la salle (en ligne) : l'écran l'anime comme une redonne locale.
  void markDealt() => _dealt = true;

  // ---- Actions du joueur local ----

  /// Le joueur clique sur une de ses cartes.
  void tapPlayerCard(String cardId) {
    if (_game.winner != null || _game.turn != Player.player) return;
    _feedback = null;
    if (mode == ChkobbaMode.manuel) {
      if (_resolvingMiss) return;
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
      onManualChoice(cardId);
      notifyListeners();
      return;
    }
    final options = getCaptureOptions(_game, Player.player, cardId);
    if (options.length > 1) {
      _pendingCapture = PendingCapture(cardId, options);
      notifyListeners();
      return;
    }
    _playPlayer(cardId);
  }

  /// Le joueur choisit une prise parmi plusieurs.
  void choosePendingCapture(List<ChkobbaCard> option) {
    final pending = _pendingCapture;
    if (pending == null) return;
    _playPlayer(
      pending.cardId,
      chosenIds: option.map((c) => c.id).toList(),
    );
  }

  void cancelPendingCapture() {
    if (_pendingCapture == null) return;
    _pendingCapture = null;
    notifyListeners();
  }

  void _playPlayer(String cardId, {List<String>? chosenIds}) {
    _pendingCapture = null;
    commitPlayerMove(cardId, chosenIds);
  }

  /// Mode manuel : ajoute ou retire une carte du tapis de la sélection (si une carte de la main est choisie).
  void tapTableCard(String tableId) {
    if (mode != ChkobbaMode.manuel || _manualCardId == null) return;
    if (_game.winner != null || _game.turn != Player.player) return;
    if (!_game.table.any((c) => c.id == tableId)) return;
    if (_resolvingMiss) return;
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
      validateManual();
      return;
    }
    notifyListeners();
  }

  /// Mode manuel : toucher le tapis vide pose la carte choisie (sans capture).
  void discardManual() {
    if (mode != ChkobbaMode.manuel || _manualCardId == null) return;
    if (_manualTableIds.isNotEmpty) return;
    validateManual();
  }

  /// Mode manuel : valide la sélection. Prise légale = ramassage ; sinon prise ratée
  /// (la carte part à l'adversaire, #1181). Sans carte du tapis choisie, c'est une pose.
  void validateManual() {
    final cardId = _manualCardId;
    if (cardId == null) return;
    if (_game.winner != null || _game.turn != Player.player) return;
    final tableIds = _manualTableIds.toList();
    _manualCardId = null;
    _manualTableIds.clear();
    _feedback = null;
    // La sélection reste éclairée jusqu'à l'envol de la prise (#1632), solo comme en ligne.
    _pendingLit = {cardId, ...tableIds};
    commitPlayerMove(cardId, tableIds.isEmpty ? null : tableIds);
  }

  // ---- Coups et plateau ----

  /// Affiche un message (ex. coup refusé en ligne), sans toucher à la partie.
  void showFeedback(String? text) {
    _feedback = text;
    notifyListeners();
  }

  /// Applique un coup déjà joué, par le joueur local ou par l'autre : message, tapis, tas, son.
  void commitMove(Player who, String cardId, ChkobbaMoveResult result) {
    final haptic = chkobbaMoveHaptic(who, result);
    if (haptic != null) GameHaptics.play(haptic);
    if (result.missed) {
      _playMissed(who, cardId, result);
      return;
    }
    _feedback = _describeMove(who, cardId, result);
    // Notre sélection manuelle (#1632) : éclairée pendant l'envol, puis oubliée.
    final pending = _pendingLit;
    final lit =
        who == Player.player && pending != null && pending.contains(cardId)
            ? pending
            : const <String>{};
    _pendingLit = null;
    _litCaptureIds = lit;
    applyBoard(
      result.state,
      haya: result.haya ? who : null,
      chkobba: result.chkobba ? who : null,
      capturer: _capturerOf(_game, result.state),
      sfx: Sfx.place,
    );
    _litCaptureIds = const {};
  }

  /// Prise ratée (#1181) : la carte jetée et la prise adverse clignotent en rouge (~1 s),
  /// puis elles partent vers l'adversaire. Le tapis n'est mis à jour qu'à la fin du clignotement.
  void _playMissed(Player who, String cardId, ChkobbaMoveResult result) {
    final taker = other(who);
    _feedback = who == Player.player ? chkobbaMissedText : null;
    _pendingLit = null;
    _resolvingMiss = true;
    _missedFlash = true;
    _missedCardId = cardId;
    _missedTableIds = {
      for (final c in result.captured)
        if (c.id != cardId) c.id,
    };
    _missedLit = true;
    notifyListeners();
    var toggles = 0;
    _missedTimer?.cancel();
    _missedTimer = Timer.periodic(chkobbaMissedBlinkInterval, (timer) {
      toggles++;
      _missedLit = !_missedLit;
      if (toggles < chkobbaMissedBlinkToggles) {
        notifyListeners();
        return;
      }
      timer.cancel();
      _resolvingMiss = false;
      _missedFlash = false;
      _missedLit = false;
      _missedCardId = null;
      _missedTableIds = {};
      applyBoard(
        result.state,
        haya: result.haya ? taker : null,
        chkobba: result.chkobba ? taker : null,
        capturer: taker,
        sfx: Sfx.place,
        missed: true,
      );
    });
  }

  String? _describeMove(Player who, String cardId, ChkobbaMoveResult result) {
    final cards = _game.hands[who]!.where((c) => c.id == cardId);
    if (cards.isEmpty) return null;
    return describeMove(
      cards.first,
      result.captured,
      byPlayer: who == Player.player,
    );
  }

  /// Fin de manche confirmée : nouvelle manche (le donneur alterne), sauf si la partie est finie.
  /// Sans manche suivante disponible (ex. en ligne, v1), le résumé reste affiché.
  void continueAfterRound() {
    final summary = _roundSummary;
    if (summary == null) return;
    final state = summary.state;
    ChkobbaState? next;
    if (state.winner == null) {
      next = nextRoundState(state);
      if (next == null) return;
      Sounds.playDeal(6);
    }
    _roundSummary = null;
    _chkobbaCards.clear();
    if (next != null) _game = next;
    opponentChoiceId = null;
    _update();
  }

  /// Fin de manche venue de la salle (en ligne, #1614) : même affichage que la fin locale.
  void showRoundSummary(ChkobbaRoundScore summary) {
    _roundSummary = summary;
    _history.add(summary);
    if (summary.state.winner != null) {
      Sounds.play(
        summary.state.winner == Player.player ? Sfx.win : Sfx.lose,
      );
      GameHaptics.end(
        won: summary.state.winner == Player.player,
      );
    }
    notifyListeners();
  }

  void startNewGame() {
    _manualCardId = null;
    _manualTableIds.clear();
    _feedback = null;
    _roundSummary = null;
    _history.clear();
    _chkobbaCards.clear();
    _pendingCapture = null;
    opponentChoiceId = null;
    _game = newGameState();
    _update();
  }

  /// Joueur dont la pile de prises s'est agrandie entre [before] et [after] (#788).
  static Player? _capturerOf(ChkobbaState before, ChkobbaState after) {
    for (final p in Player.values) {
      if (after.won[p]!.length > before.won[p]!.length) return p;
    }
    return null;
  }

  /// Applique un état de plateau : bannières, célébrations, sons et retour tactile.
  void applyBoard(
    ChkobbaState next, {
    Player? haya,
    Player? chkobba,
    Player? capturer,
    Sfx? sfx,
    bool missed = false,
  }) {
    _game = next;
    opponentChoiceId = null;
    if (chkobba != null) {
      (_chkobbaCards[chkobba] ??= []).add(next.won[chkobba]!.last);
      _chkobbaBy = chkobba;
      _chkobbaTimer?.cancel();
      _chkobbaTimer = Timer(chkobbaHayaDuration, () {
        _chkobbaBy = null;
        notifyListeners();
      });
    }
    if (haya != null) {
      _hayaBy = haya;
      _hayaTimer?.cancel();
      _hayaTimer = Timer(chkobbaHayaDuration, () {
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
    _showcaseSerial++;
    _showcaseTimer?.cancel();
    _showcaseTimer = Timer(kind.lifetime, () {
      _showcase = null;
      notifyListeners();
      // L'animation est finie : l'adversaire peut enfin jouer.
      scheduleNext();
    });
  }

  /// Notifie l'interface puis programme la prochaine étape automatique.
  void _update() {
    notifyListeners();
    scheduleNext();
  }

  /// Remplace le minuteur principal (une seule étape de jeu programmée à la fois).
  void replaceTimer(Duration delay, void Function() action) {
    _timer?.cancel();
    _timer = Timer(delay, action);
  }

  /// Programme la prochaine étape : redonne, décompte, ou tour de l'adversaire.
  void scheduleNext() {
    _timer?.cancel();
    _timer = null;
    final state = _game;
    if (_roundSummary != null || state.winner != null) return;
    // Une animation en cours (célébration, prise ratée) bloque l'adversaire jusqu'à sa fin.
    if (_showcase != null) return;
    if (_motionCount > 0) return;

    // Manche épuisée : on redistribue tant que le paquet n'est pas vide, sinon on compte les points.
    // Les redonnes sont déterministes (le paquet est déjà mélangé), donc identiques sur chaque appareil.
    if (state.hands[Player.player]!.isEmpty &&
        state.hands[Player.opponent]!.isEmpty) {
      if (state.deck.isNotEmpty) {
        replaceTimer(const Duration(milliseconds: 1000), () {
          if (_motionCount > 0) return;
          _game = dealHands(_game);
          Sounds.playDeal(6);
          _dealt = true;
          _update();
        });
      } else if (state.table.isNotEmpty && state.lastCapturer != null) {
        // Les cartes restantes partent au dernier preneur, sous les yeux (#2250).
        replaceTimer(chkobbaSweepDelay, () {
          if (_motionCount > 0) return;
          _sweepTable();
        });
      } else {
        replaceTimer(const Duration(milliseconds: 1500), () {
          if (_motionCount > 0) return;
          final result = scoreRound(_game);
          _game = result.state;
          _roundSummary = result;
          _history.add(result);
          if (result.state.winner != null) {
            Sounds.play(
              result.state.winner == Player.player ? Sfx.win : Sfx.lose,
            );
            GameHaptics.end(
              won: result.state.winner == Player.player,
            );
          }
          _update();
        });
      }
      return;
    }

    if (!isOpponentThinking) return;
    scheduleOpponentTurn();
  }

  /// Ramasse le tapis avant le décompte : mêmes points que [scoreRound], qui
  /// fait sinon ce transfert au moment d'afficher le tableau (#2250).
  void _sweepTable() {
    final taker = _game.lastCapturer!;
    _litCaptureIds = {for (final c in _game.table) c.id};
    _game = _game.copyWith(
      won: {
        ..._game.won,
        taker: [..._game.won[taker]!, ..._game.table],
      },
      table: [],
    );
    Sounds.play(Sfx.place);
    _update();
    _litCaptureIds = const {};
  }

  @override
  void dispose() {
    _missedTimer?.cancel();
    _timer?.cancel();
    _hayaTimer?.cancel();
    _chkobbaTimer?.cancel();
    _showcaseTimer?.cancel();
    super.dispose();
  }
}

/// Vibration du coup du joueur (#2319). Les prises passent par [CaptureFeedback].
Haptic? chkobbaMoveHaptic(Player who, ChkobbaMoveResult result) {
  if (who != Player.player) return null;
  if (result.missed) return Haptic.invalid;
  return result.captured.isEmpty ? Haptic.place : null;
}
