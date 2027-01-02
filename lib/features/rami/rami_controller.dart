import '../../core/services/persistent_game_controller.dart';
import '../../core/services/saved_game_store.dart';

import 'dart:async';

import '../../game/common.dart';
import '../../game/rami.dart' as rules;
import '../../game/table_seats.dart';
import '../../core/audio/sounds.dart';
import '../../core/feedback/haptics.dart';
import 'rami_hand_links.dart';
import 'rami_sounds.dart';
import '../../core/strings.dart';

/// Délai d'une action de l'IA (#391 : 950 ms pour suivre les coups adverses).
const ramiAiDelay = Duration(milliseconds: 950);

/// Durée vol d'un coup adverse (#368) : assez lente pour être suivie, sous [ramiAiDelay].
const ramiAiFlightDuration = Duration(milliseconds: 800);

/// Tri de la main : par couleur ou par valeur (sortHand du source).
enum RamiSortMode { suit, rank }

/// Où une carte glissée a été relâchée. L'écran le calcule à partir de la position du doigt.
sealed class RamiDropTarget {
  const RamiDropTarget();
}

/// Sur une carte de la main ; [after] = relâchée à droite du milieu de la carte.
final class RamiDropHand extends RamiDropTarget {
  const RamiDropHand(this.id, {required this.after});

  final String id;
  final bool after;

  @override
  bool operator ==(Object other) =>
      other is RamiDropHand && other.id == id && other.after == after;

  @override
  int get hashCode => Object.hash(id, after);
}

/// Sur un paquet du tapis ; [right] = relâchée à droite du milieu du paquet (#1092).
/// Ids triés dans l'ordre de la main affichée. Le joker d'un nouveau paquet se place d'après cet ordre (#1687).
List<String> sortIdsByHand(List<String> ids, List<rules.RamiCard> hand) {
  final rank = {for (var i = 0; i < hand.length; i++) hand[i].id: i};
  int at(String id) => rank[id] ?? 1 << 20;
  return [...ids]..sort((a, b) => at(a).compareTo(at(b)));
}

final class RamiDropMeld extends RamiDropTarget {
  const RamiDropMeld(this.id, {this.right = true});

  final String id;
  final bool right;

  @override
  bool operator ==(Object other) =>
      other is RamiDropMeld && other.id == id && other.right == right;

  @override
  int get hashCode => Object.hash(id, right);
}

/// Côté choisi par un tap sur un paquet : vrai si le tap est dans la moitié droite (#1327).
bool ramiLayOffRight(double tapX, double width) => tapX > width / 2;

/// Vrai si l'unique carte sélectionnée de la main est un joker (#1377).
bool ramiSelectedIsJoker(List<String> selected, List<rules.RamiCard> hand) {
  if (selected.length != 1) return false;
  final matches = hand.where((c) => c.id == selected.first);
  return matches.isNotEmpty && matches.first.isJoker;
}

final class RamiDropTable extends RamiDropTarget {
  const RamiDropTable();
}

final class RamiDropDiscard extends RamiDropTarget {
  const RamiDropDiscard();
}

/// Tri stable par couleur ou par valeur, jokers à la fin (comme sortHand du source).
List<rules.RamiCard> sortRamiHand(
  List<rules.RamiCard> hand,
  RamiSortMode mode,
) {
  int suitOrder(rules.RamiCard card) => card.isJoker ? 4 : card.suit!.index;
  int rankKey(rules.RamiCard card) => card.isJoker ? 99 : card.rank;
  int compare(rules.RamiCard a, rules.RamiCard b) {
    final bySuit = suitOrder(a) - suitOrder(b);
    final byRank = rankKey(a) - rankKey(b);
    if (mode == RamiSortMode.suit) {
      return bySuit != 0 ? bySuit : byRank;
    }
    return byRank != 0 ? byRank : bySuit;
  }

  final indexed = [
    for (var i = 0; i < hand.length; i++) (index: i, card: hand[i]),
  ];
  indexed.sort((x, y) {
    final c = compare(x.card, y.card);
    return c != 0 ? c : x.index.compareTo(y.index);
  });
  return [for (final entry in indexed) entry.card];
}

/// Tapis armé : une carte ou un groupe est sélectionné (tap) ou en cours de glisser.
/// Le tapis accepte alors la pose à gauche, à droite, ou en nouveau paquet (jokers compris).
bool ramiTableArmed({
  required bool canPlay,
  required bool dragging,
  required int selectedCount,
}) =>
    canPlay && (dragging || selectedCount > 0);

/// État et actions d'une partie de Rami (logique de RamiGameScreen.tsx).
/// Les règles restent dans lib/game/rami.dart ; ce contrôleur gère la sélection,
/// l'ordre de la main et le tour de l'IA, comme les useState et useEffect du source.
class RamiController extends PersistentGameController {
  RamiController({
    required this.targetScore,
    required this.difficulty,
    this.onMessage,
    RandomDouble? random,
    SavedGameStore? store,
    this.seats = TableSeats.solo,
  })  : _random = random,
        _game = rules.newMatchFor(
          players: seats.count,
          targetScore: targetScore,
          random: random,
        ),
        super(store: store, gameKey: 'rami') {
    if (store == null) _reschedule();
  }

  final int targetScore;
  final rules.AiLevel difficulty;

  /// Qui est à chaque siège (#2360) : en solo, le joueur au siège 0 et trois bots.
  final TableSeats seats;

  /// Siège du joueur de cet appareil.
  int get me => seats.local;

  /// Message d'erreur ou d'information pour l'écran (un coup refusé).
  final void Function(String message)? onMessage;
  final RandomDouble? _random;

  rules.RamiState _game;
  final List<String> _selected = [];
  List<String> _order = [];
  Timer? _timer;
  bool _disposed = false;

  rules.RamiState get game => _game;

  List<String> get selected => List.unmodifiable(_selected);

  bool get myTurn => _game.turn == me && _game.phase != rules.RamiPhase.end;

  bool get canDraw => myTurn && _game.phase == rules.RamiPhase.draw;

  bool get canPlay => myTurn && _game.phase == rules.RamiPhase.play;

  bool get opened => _game.opened[me];

  List<rules.RamiCard> get hand => _game.hands[me];

  rules.RamiCard? get top => _game.discard.isEmpty ? null : _game.discard.last;

  /// Cartes glissées sur le tapis mais pas encore posées : le paquet se forme une carte à la fois (#874).
  final List<String> _draft = [];

  List<String> get draftIds => List.unmodifiable(_draft);

  /// Cartes du paquet en cours, dans l'ordre de dépose (elles restent en main côté moteur).
  List<rules.RamiCard> get draftCards => [
        for (final id in _draft)
          for (final card in hand)
            if (card.id == id) card,
      ];

  /// Main affichée : l'ordre choisi par le joueur, les nouvelles cartes à la fin.
  /// Les cartes du paquet en cours sont sur le tapis, donc absentes de la main.
  List<rules.RamiCard> get displayed {
    final visible = [
      for (final card in hand)
        if (!_draft.contains(card.id)) card,
    ];
    final byId = {for (final card in visible) card.id: card};
    final known = [
      for (final id in _order)
        if (byId[id] != null) byId[id]!,
    ];
    // Pas de tri automatique (#877) : la main garde l'ordre de distribution.
    if (known.isEmpty) return visible;
    final seen = {for (final card in known) card.id};
    return [
      ...known,
      for (final card in visible)
        if (!seen.contains(card.id)) card,
    ];
  }

  /// Paquets valides formés par des cartes voisines dans la main affichée.
  List<List<rules.RamiCard>> get groups => rules.meldGroups(displayed);

  /// Numéro de paquet de chaque carte (pour la barre colorée).
  Map<String, int> get groupOf {
    final map = <String, int>{};
    final all = groups;
    for (var i = 0; i < all.length; i++) {
      for (final card in all[i]) {
        map[card.id] = i;
      }
    }
    return map;
  }

  int get readyPoints =>
      groups.fold(0, (sum, group) => sum + rules.pointsOf(group));

  /// Seuil de l'ouverture en cours : 51, puis strictement plus que la précédente.
  int get openMinimum => rules.minOpening(_game);

  List<rules.RamiCard> get selectedCards => [
        for (final card in displayed)
          if (_selected.contains(card.id)) card,
      ];

  bool get selectionIsMeld =>
      selectedCards.length >= 3 && rules.isValidMeld(selectedCards);

  /// Aperçu sur le tapis : une sélection valide peut être posée d'un tap ou d'un glisser (#940).
  bool get canPoseSelection => canPlay && selectionIsMeld;

  /// Ajout d'une carte à un paquet : après ouverture, ou avant ouverture sur un paquet posé
  /// pendant ce tour (#838). Dernière carte en main : seule la défausse reste active (#1565).
  bool get layEligible =>
      canPlay &&
      (opened || _game.staged.isNotEmpty) &&
      _selected.length == 1 &&
      hand.length > 1;

  /// Joker sélectionné : chaque paquet affiche alors ses zones gauche et droite (#1377).
  bool get selectedIsJoker => ramiSelectedIsJoker(_selected, hand);

  /// Id de la carte sélectionnée, si une seule carte l'est (#1935).
  String? get selectedCardId => _selected.length == 1 ? _selected.first : null;

  /// Vrai si des poses de ce tour (avant ouverture) peuvent encore être annulées.
  /// Caché dès que la mise min est atteinte (#1374) : le joueur est alors ouvert.
  bool get canCancel =>
      canPlay &&
      !opened &&
      _game.staged.isNotEmpty &&
      _stagedPoints < openMinimum;

  int get _stagedPoints =>
      _game.staged.fold(0, (sum, group) => sum + rules.pointsOf(group));

  /// Valeur des paquets posés ce tour, avant ouverture (#1620) : chip « 37 / 51 ».
  int get stagedPoints => _stagedPoints;

  /// Chip de valeur visible pendant la pose avant ouverture (#1620).
  bool get showStagedPoints => canPlay && !opened && _game.staged.isNotEmpty;

  /// Défausse visible et active : masquée tant qu'un paquet posé avant ouverture reste en attente.
  bool get canDiscard => canPlay && rules.canDiscard(_game);

  /// Remettre la carte prise : possible seulement tant qu'aucun paquet n'a été déposé ce tour.
  bool get canReturnTaken {
    final taken = _game.takenId;
    if (!canPlay || taken == null) return false;
    if (!rules.canReturnTakenCard(_game)) return false;
    return hand.any((card) => card.id == taken);
  }

  /// Paquet à poser pour une carte glissée : la sélection si elle est valide, sinon le paquet voisin.
  List<rules.RamiCard> groupFor(String id) {
    if (_selected.contains(id) &&
        selectedCards.length >= 3 &&
        rules.isValidMeld(selectedCards)) {
      return selectedCards;
    }
    for (final group in groups) {
      if (group.any((card) => card.id == id)) return group;
    }
    return const <rules.RamiCard>[];
  }

  /// Un tap sélectionne ou désélectionne une carte.
  void tap(String id) {
    if (!canPlay) return;
    // Un paquet lié se sélectionne d'un bloc : toucher une carte prend tout le paquet (#2018).
    final members = links.membersOf(id);
    if (_selected.contains(id)) {
      _selected.removeWhere(members.contains);
    } else {
      for (final member in members) {
        if (!_selected.contains(member)) _selected.add(member);
      }
    }
    notifyListeners();
  }

  /// La carte [id] devient la seule sélectionnée (les autres sont désélectionnées).
  /// Sans effet si elle est déjà seule sélectionnée.
  void selectOnly(String id) {
    if (!canPlay) return;
    if (_selected.length == 1 && _selected.first == id) return;
    _selected
      ..clear()
      ..add(id);
    notifyListeners();
  }

  /// Appui maintenu : sélectionne la carte, sans retirer la sélection déjà faite.
  void selectHeld(String id) {
    if (_selected.contains(id)) return;
    selectOnly(id);
  }

  /// Glisser maintenu : sélectionne [id] (et son paquet lié) et désélectionne [leaving],
  /// la carte touchée juste avant pendant ce glisser, sauf si elle figure dans [keep]
  /// (sélectionnée avant l'appui). Une carte déjà sélectionnée reste sélectionnée.
  void glideSelect(String id, {String? leaving, Set<String> keep = const {}}) {
    if (!canPlay) return;
    var changed = false;
    if (leaving != null && leaving != id) {
      for (final member in links.membersOf(leaving)) {
        if (!keep.contains(member) && _selected.remove(member)) changed = true;
      }
    }
    for (final member in links.membersOf(id)) {
      if (!_selected.contains(member)) {
        _selected.add(member);
        changed = true;
      }
    }
    if (changed) notifyListeners();
  }

  void drawFromStock() {
    if (!canDraw) return;
    _keepOrder();
    _apply(_next(const rules.RamiDraw()));
  }

  void drawFromDiscard() {
    if (!canDraw) return;
    _keepOrder();
    _apply(
      _next(const rules.RamiTakeDiscard()),
      _game.firstTour
          ? Strings.ramiFirstTourNoDiscard
          : Strings.ramiDiscardNeedsLay,
    );
  }

  /// Remet la carte prise à la défausse, si elle n'a pas encore été posée.
  void returnTaken() => _apply(
        _next(const rules.RamiReturnTaken()),
        Strings.ramiReturnRefused,
      );

  /// Fige l'ordre affiché avant une pioche : la carte piochée arrive alors à la fin de la main.
  void _keepOrder() {
    if (_order.isEmpty) _order = [for (final card in displayed) card.id];
  }

  /// Message d'un refus de pose : première tournée, ou simple combinaison invalide.
  String get _poseFailure =>
      _game.firstTour ? Strings.ramiFirstTourNoLay : Strings.notAMeld;

  /// Pose la sélection comme combinaison. L'ordre est celui de la main affichée : un joker
  /// placé à droite prend la carte la plus haute (#838).
  void pose() {
    if (rules.jokerMisplaced(selectedCards)) {
      onMessage?.call(Strings.notAMeld);
      return;
    }
    _apply(
      _next(rules.RamiPose([for (final card in selectedCards) card.id])),
      _poseFailure,
    );
  }

  /// Annule les poses du tour en cours : les cartes reviennent en main.
  void cancel() {
    if (_draft.isNotEmpty) {
      _draft.clear();
      notifyListeners();
    }
    _apply(_next(const rules.RamiCancel()));
  }

  /// Cartes du paquet en cours, dans l'ordre de la main affichée.
  List<rules.RamiCard> sortedDraftCards() => [
        for (final id in sortIdsByHand(_draft, displayed))
          for (final card in displayed)
            if (card.id == id) card,
      ];

  /// Une carte glissée sur le tapis rejoint le paquet en cours. Dès qu'il est valide, il est posé (#874).
  void _addToDraft(String id) {
    if (_draft.contains(id)) return;
    _draft.add(id);
    final cards = draftCards;
    if (cards.length >= 3 && rules.isValidMeld(cards)) {
      if (rules.jokerMisplaced(sortedDraftCards())) {
        onMessage?.call(Strings.notAMeld);
        return;
      }
      // Ordre de la main affiché, pas l'ordre de glisser : sinon le joker change de côté selon le geste (#1687).
      _apply(
        _next(rules.RamiPose(sortIdsByHand(_draft, displayed))),
        _poseFailure,
      );
      return;
    }
    notifyListeners();
  }

  /// Retire une carte du paquet en cours : elle redevient une carte de la main.
  void removeFromDraft(String id) {
    if (!_draft.remove(id)) return;
    notifyListeners();
  }

  /// Paquet posé pendant le tour, repris en main avant ouverture seulement (#661, #1355).
  bool canTakeBack(String meldId) =>
      canPlay && !opened && rules.isTurnMeld(_game, meldId);

  /// Action d'appui long sur un paquet : null hors du tour ou si rien n'est repris.
  void Function()? takeBackAction(String meldId) =>
      canTakeBack(meldId) ? () => takeBackMeld(meldId) : null;

  void takeBackMeld(String meldId) {
    if (!canTakeBack(meldId)) return;
    _apply(_next(rules.RamiTakeBack(meldId)), Strings.ramiCannotLayOff);
  }

  void takeBackCard(String cardId, String meldId) {
    if (!canTakeBack(meldId)) return;
    _apply(
      _next(rules.RamiTakeBackCard(cardId, meldId)),
      Strings.ramiCannotLayOff,
    );
  }

  void layOffCard(String cardId, String meldId, {bool left = false}) {
    // Première tournée : aucune pose possible, quel que soit le paquet visé.
    if (_game.firstTour) {
      onMessage?.call(Strings.ramiFirstTourNoLay);
      return;
    }
    // Avant ouverture, il faut avoir posé au moins un paquet ce tour (rami directe).
    if (!opened && _game.staged.isEmpty) {
      onMessage?.call(
        "Pose d'abord un paquet, ou ouvre avec $openMinimum points",
      );
      return;
    }
    _apply(
      _next(rules.RamiLayOff(cardId, meldId, left: left)),
      Strings.ramiCannotLayOff,
    );
  }

  /// Ajoute la carte sélectionnée sur une combinaison de la table.
  /// Un joker part à droite ou à gauche selon [right] (tap sur la moitié du paquet, #1327).
  void layOffSelected(String meldId, {bool right = true}) {
    if (_selected.length != 1) {
      onMessage?.call(Strings.ramiSelectCardThenMeld);
      return;
    }
    final card = hand.where((c) => c.id == _selected.first);
    final isJoker = card.isNotEmpty && card.first.isJoker;
    layOffCard(_selected.first, meldId, left: isJoker && !right);
  }

  void discardOne(String cardId) {
    // Carte prise non posée (ou la carte prise elle-même) : la défausse est bloquée.
    final failure = _game.takenId != null
        ? Strings.ramiCannotDiscardTaken
        : Strings.ramiDiscardRefused;
    _apply(_next(rules.RamiDiscard(cardId)), failure);
  }

  /// Défausse la carte sélectionnée.
  void discardSelected() {
    if (_selected.length != 1) {
      onMessage?.call(Strings.ramiSelectDiscard);
      return;
    }
    discardOne(_selected.first);
  }

  /// Paquets liés de la main (#2018) : visuels, sans effet sur les règles.
  final RamiHandLinks links = RamiHandLinks();

  /// Vrai si Lier peut agir : deux cartes sélectionnées, ou au moins une combinaison en main.
  bool get canLinkSelected =>
      _selected.length >= 2 || _autoLinkGroups().isNotEmpty;

  /// Vrai s'il existe au moins un paquet lié à défaire.
  bool get canUnlinkSelected => !links.isEmpty;

  /// Combinaisons de la main à lier automatiquement (cartes libres seulement).
  List<List<String>> _autoLinkGroups() => [
        for (final group in groups)
          if (group.length >= 2 &&
              group.every((card) => links.groupIndexOf(card.id) == null))
            [for (final card in group) card.id],
      ];

  /// Lie la sélection en un paquet serré. Sans sélection, lie chaque combinaison de la main
  /// (#2018), puis range les paquets à gauche.
  void linkSelected() {
    if (!canLinkSelected) return;
    if (_selected.length >= 2) {
      links.link(_selected);
    } else {
      for (final ids in _autoLinkGroups()) {
        links.link(ids);
      }
    }
    _selected.clear();
    _linksToFront();
    notifyListeners();
  }

  /// Défait les paquets liés : ceux de la sélection, ou tous sans sélection.
  void unlinkSelected() {
    if (!canUnlinkSelected) return;
    if (_selected.isEmpty) {
      links.clear();
    } else {
      for (final id in List.of(_selected)) {
        links.unlink(id);
      }
    }
    _selected.clear();
    notifyListeners();
  }

  /// Range les paquets liés à gauche de la main, chacun d'un bloc, le reste à droite (#2018).
  void _linksToFront() {
    final ids = [for (final card in displayed) card.id];
    final front = [
      for (final group in links.groups)
        for (final id in group)
          if (ids.contains(id)) id,
    ];
    _order = [
      ...front,
      for (final id in ids)
        if (!front.contains(id)) id,
    ];
  }

  RamiSortMode _nextSort = RamiSortMode.rank;

  /// Bouton Trier (#2209) : alterne tri par valeur puis par couleur.
  void sortNext() {
    final mode = _nextSort;
    _nextSort =
        mode == RamiSortMode.rank ? RamiSortMode.suit : RamiSortMode.rank;
    sortBy(mode);
  }

  /// Trie les cartes libres de la main ; les paquets liés gardent leur place (#2020).
  void sortBy(RamiSortMode mode) {
    final shown = displayed;
    final free = [
      for (final card in shown)
        if (links.groupIndexOf(card.id) == null) card,
    ];
    final sorted = sortRamiHand(free, mode);
    final ids = <String>[];
    var next = 0;
    for (final card in shown) {
      if (links.groupIndexOf(card.id) != null) {
        ids.add(card.id);
      } else {
        ids.add(sorted[next].id);
        next++;
      }
    }
    _order = ids;
    notifyListeners();
  }

  /// Relâcher une carte de la main devant une autre la déplace à cet endroit.
  void _moveCard(String id, String targetId, bool after) {
    if (id == targetId) return;
    final ids = [
      for (final card in displayed)
        if (card.id != id) card.id,
    ];
    final at = ids.indexOf(targetId);
    if (at < 0) return;
    ids.insert(after ? at + 1 : at, id);
    _order = ids;
    notifyListeners();
  }

  /// Traite le relâchement d'une carte glissée selon sa cible.
  void dropCard(String id, RamiDropTarget? target) {
    if (target == null) return;
    final t = target;
    if (t is RamiDropHand) {
      _moveCard(id, t.id, t.after);
      return;
    }
    if (!canPlay) {
      onMessage?.call(canDraw ? Strings.drawFirst : Strings.waitTurn);
      return;
    }
    if (t is RamiDropDiscard) {
      discardOne(id);
      return;
    }
    if (t is RamiDropMeld) {
      // Joker relâché à gauche du paquet : il part en tête (#1092).
      layOffCard(id, t.id, left: !t.right);
      return;
    }
    // Carte sélectionnée glissée sur le tapis : la sélection valide est posée d'un coup (#940).
    if (_selected.contains(id) && canPoseSelection) {
      pose();
      return;
    }
    // Relâché sur la table : la carte rejoint le paquet en cours, carte par carte (#874).
    _addToDraft(id);
  }

  /// Vrai si relâcher [cardId], pris dans le paquet [fromMeldId], sur [target] changerait la partie.
  /// Sert à l'aperçu pendant le glissement : un geste refusé n'affiche rien (#1395).
  bool canMoveFromMeld(
      String cardId, String fromMeldId, RamiDropTarget? target) {
    if (!canPlay || target == null) return false;
    final t = target;
    if (t is RamiDropHand) {
      final next = rules.takeBackFromMeld(_game, cardId, fromMeldId);
      return !identical(next, _game);
    }
    if (t is RamiDropMeld) {
      final next = rules.moveBetweenMelds(_game, cardId, fromMeldId, t.id);
      return !identical(next, _game);
    }
    return false;
  }

  /// Carte glissée depuis un paquet posé pendant le tour : vers la main ou un autre paquet (#898).
  void moveFromMeld(String cardId, String fromMeldId, RamiDropTarget? target) {
    if (!canPlay || target == null) return;
    final t = target;
    if (t is RamiDropHand) {
      _apply(
        _next(rules.RamiTakeBackCard(cardId, fromMeldId)),
        Strings.ramiCannotLayOff,
      );
      return;
    }
    if (t is RamiDropMeld) {
      _apply(
        _next(rules.RamiMoveCard(cardId, fromMeldId, t.id)),
        Strings.ramiCannotLayOff,
      );
    }
  }

  void nextRound() {
    _game = _next(const rules.RamiNextRound());
    _selected.clear();
    _order = [];
    links.clear();
    _reschedule();
    notifyListeners();
  }

  void restart() {
    _game = rules.newMatchFor(
      players: seats.count,
      targetScore: targetScore,
      random: _random,
    );
    _selected.clear();
    _order = [];
    links.clear();
    _reschedule();
    notifyListeners();
  }

  /// État après [action] : le seul chemin par lequel le joueur modifie la partie.
  rules.RamiState _next(rules.RamiAction action) =>
      rules.applyRamiAction(_game, action, _random);

  /// Applique une action du joueur. Une action refusée renvoie le même état (identical) et prévient l'écran.
  void _apply(rules.RamiState next, [String? failure]) {
    if (identical(next, _game)) {
      if (failure != null) {
        GameHaptics.play(Haptic.invalid);
        onMessage?.call(failure);
      }
      return;
    }
    _play(next);
    _draft.clear();
    _selected.clear();
    _reschedule();
    notifyListeners();
  }

  /// Passe à [next] et joue les sons de l'action (joueur ou adversaire) sans bloquer le tour.
  void _play(rules.RamiState next) {
    final sounds = ramiTransitionSounds(_game, next, me);
    final haptic = ramiHaptic(_game, next, me);
    if (haptic != null) GameHaptics.play(haptic);
    _game = next;
    // Sans cela, une carte reprise (joker) resterait liée à des cartes absentes (#2377).
    links.retain({for (final card in hand) card.id});
    for (final sfx in sounds) {
      Sounds.play(sfx);
    }
  }

  /// Une seule action IA programmée à la fois, reprogrammée après chaque changement.
  void _reschedule() {
    _timer?.cancel();
    _timer = null;
    // Seuls les bots sont joués ici : un joueur distant envoie ses coups.
    if (_disposed ||
        _game.phase == rules.RamiPhase.end ||
        !seats.isBot(_game.turn)) {
      return;
    }
    _timer = Timer(ramiAiDelay, _aiStep);
  }

  /// Animations de coups adverses en cours (#1586) : l'IA n'enchaîne pas tant qu'elles ne sont pas finies.
  int _animating = 0;
  bool _aiWaiting = false;

  /// Un vol d'un coup adverse démarre : l'IA attend sa fin avant son coup suivant.
  void beginAnimation() => _animating++;

  /// Un vol d'un coup adverse est fini ; si l'IA attendait, son tour reprend.
  void endAnimation() {
    if (_animating > 0) _animating--;
    if (_animating == 0 && _aiWaiting) {
      _aiWaiting = false;
      if (!_disposed) _reschedule();
    }
  }

  void _aiStep() {
    _timer = null;
    if (_animating > 0) {
      _aiWaiting = true;
      return;
    }
    final next = rules.aiStep(_game, difficulty, _random);
    // Sans progrès, on s'arrête : le même état relancerait la même action.
    if (identical(next, _game)) return;
    _play(next);
    _reschedule();
    notifyListeners();
  }

  @override
  Map<String, dynamic>? snapshot() =>
      _game.matchWinner != null ? null : _game.toJson();

  @override
  void applySnapshot(Map<String, dynamic> json) =>
      _game = rules.RamiState.fromJson(json);

  @override
  void startFresh() => _reschedule();

  @override
  void newGame() => restart();

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    _timer = null;
    super.dispose();
  }
}

/// Vibration d'une action (#2321) : fin de manche, puis pioche et pose du joueur
/// local (siège [me]).
Haptic? ramiHaptic(
  rules.RamiState before,
  rules.RamiState after, [
  int me = 0,
]) {
  if (identical(before, after) || after.round != before.round) return null;
  final winner = after.roundResult?.winner;
  if (before.roundResult == null && winner != null) {
    return winner == me ? Haptic.win : Haptic.lose;
  }
  if (before.turn != me) return null;
  final now = after.hands[me].length;
  final was = before.hands[me].length;
  if (now > was) return Haptic.draw;
  return now < was || after.table.length > before.table.length
      ? Haptic.place
      : null;
}
