import '../../core/services/persistent_game_controller.dart';
import '../../core/services/saved_game_store.dart';

import 'dart:async';

import '../../game/coinche.dart';
import '../../game/table_seats.dart';
import 'coinche_seats.dart';
import '../../core/audio/sounds.dart';
import '../../core/feedback/haptics.dart';
import '../../game/common.dart';
import '../../core/menu/menu_models.dart';

/// Une annonce à animer sur la place de son auteur (#2102).
final class CallFx {
  const CallFx({required this.id, required this.seat, required this.action});

  final int id;
  final Seat seat;
  final BidAction action;
}

/// État et actions d'une partie de Coinche (logique de CoincheGameScreen.tsx).
///
/// Les règles restent dans lib/game/coinche.dart. Ce contrôleur ne fait que
/// programmer les tours de l'IA et les transitions (ramassage, fin de manche, donne),
/// avec les mêmes délais que les useEffect du source.
class CoincheController extends PersistentGameController {
  /// Durée d'une animation de passe ou d'annonce (#2102).
  static const callFxDuration = Duration(milliseconds: 900);

  /// Inactivité après laquelle la dernière carte du joueur part seule (#1146).
  static const lastCardDelay = Duration(seconds: 2);

  /// Profil de chaque bot (#1459). Sud n'en a pas : un bot qui y joue est équilibré.
  static const _profiles = {
    Seat.west: CoincheProfile.prudent,
    Seat.north: CoincheProfile.risque,
    Seat.east: CoincheProfile.bluffeur,
  };

  CoincheController({
    required this.target,
    required this.difficulty,
    RandomDouble? random,
    SavedGameStore? store,
    this.seats = TableSeats.solo,
  })  : _random = random,
        _match = newMatch(target),
        _round = dealRound(firstDealer, random),
        super(store: store, gameKey: 'coinche') {
    if (store == null) _reschedule();
  }

  final int target;
  final Difficulty difficulty;

  /// Qui est à chaque siège (#2360) : en solo, le joueur au sud et trois bots.
  final TableSeats seats;
  final RandomDouble? _random;

  CoincheMatch _match;
  RoundState _round;
  CoincheRoundResult? _summary;
  Suit? _choiceMode;
  int? _choiceValue;
  Timer? _timer;
  bool _disposed = false;

  // Animations des annonces, une à la fois (#2102).
  final List<CallFx> _callFxQueue = [];
  CallFx? _activeFx;
  Timer? _fxTimer;
  int _fxSerial = 0;

  List<String>? _avatarIds;

  /// Avatars des 4 sièges (indexés par Seat), null tant qu'ils ne sont pas tirés.
  List<String>? get avatarIds => _avatarIds;

  /// Tirage de l'écran : ignoré si des avatars sont déjà là (partie reprise, #1027).
  /// [drawn] est donné par position : le joueur local d'abord.
  void seatAvatars(List<String> drawn) {
    final kept = _avatarIds;
    // Le siège du joueur suit toujours le profil courant.
    _avatarIds = kept == null
        ? seats.bySeat(drawn)
        : ([...kept]..[seats.local] = drawn.first);
    notifyListeners();
  }

  CoincheMatch get match => _match;
  RoundState get round => _round;

  /// Annonce dont l'animation est en cours sur sa place, sinon null.
  CallFx? get activeCallFx => _activeFx;

  /// Vrai tant qu'une animation d'annonce est en cours ou en attente :
  /// les bots attendent, et le panneau d'annonce du joueur reste masqué.
  bool get callsBusy =>
      _activeFx != null || _callFxQueue.isNotEmpty || _dealing;

  /// Vrai pendant l'animation de distribution : ni les bots ni le joueur n'agissent (#2110).
  bool _dealing = false;
  bool get dealing => _dealing;

  /// Pose ou lève l'attente de la distribution. À la fin, les bots reprennent leur tour.
  void setDealing(bool value) {
    if (_dealing == value) return;
    _dealing = value;
    if (value) {
      _timer?.cancel();
      _timer = null;
    } else {
      _reschedule();
    }
    if (!_disposed) notifyListeners();
  }

  /// Récapitulatif de la manche terminée, affiché tant qu'il n'est pas fermé.
  CoincheRoundResult? get summary => _summary;

  Suit? get choiceMode => _choiceMode;
  int? get choiceValue => _choiceValue;

  /// Le jeu aléatoire est réservé au niveau facile (même règle que le source).
  bool get randomPlay => difficulty == Difficulty.facile;

  AiLevel get aiLevel => aiLevelFor(AiLevel.values, difficulty);

  bool get isBiddingTurn =>
      _round.phase == CoinchePhase.bidding && _round.turn == seats.me;

  bool get isHumanPlayTurn =>
      _round.phase == CoinchePhase.playing && _round.turn == seats.me;

  /// Main du joueur, triée comme le source.
  List<CoincheCard> get hand => sortHand(_round.hands[seats.me]!);

  /// Identifiants des cartes jouables au tour du joueur.
  Set<String> get legalIds => isHumanPlayTurn && !_dealing
      ? legalCards(_round, seats.me).map((card) => card.id).toSet()
      : const <String>{};

  int get minValue => minBidValue(_round);

  bool get canContre {
    final contract = _round.contract;
    return contract != null &&
        contract.multiplier == 1 &&
        teamOf(contract.seat) == seats.theirTeam;
  }

  bool get canSurcoinche {
    final contract = _round.contract;
    return contract != null &&
        contract.multiplier == 2 &&
        teamOf(contract.seat) == seats.myTeam;
  }

  /// Valeurs proposées : 170 et 180 seulement avec la belote de la couleur choisie.
  List<int> get bidValues {
    final mode = _choiceMode;
    final belote = mode != null && holdsBelote(_round.hands[seats.me]!, mode);
    return [
      for (var v = minBid; v <= (belote ? maxBeloteBid : maxBid); v += 10) v,
      capotBid,
    ];
  }

  bool canChooseValue(int value) =>
      value >= minValue && (_round.contract?.multiplier ?? 1) == 1;

  void setChoiceMode(Suit mode) {
    _choiceMode = mode;
    final value = _choiceValue;
    if (value != null && !bidValues.contains(value)) _choiceValue = null;
    notifyListeners();
  }

  void setChoiceValue(int value) {
    _choiceValue = value;
    notifyListeners();
  }

  /// Valeurs en raccourci dans le panneau d'annonce (#1522).
  List<int> get quickBidValues => bidValues.take(4).toList();

  /// Valeur atteinte par le bouton − ([delta] = -1) ou + (1), null si aucune (#1522).
  int? steppedValue(int delta) {
    final values = bidValues.where(canChooseValue).toList();
    if (values.isEmpty) return null;
    final current = _choiceValue;
    final index = current == null ? -1 : values.indexOf(current);
    // Sans choix valable : + donne la plus petite annonce possible.
    if (index < 0) return delta > 0 ? values.first : null;
    final next = index + delta;
    return next < 0 || next >= values.length ? null : values[next];
  }

  void stepChoiceValue(int delta) {
    final value = steppedValue(delta);
    if (value != null) setChoiceValue(value);
  }

  /// Annonce de l'humain : passe, contre, surcoinche, ou valeur + atout choisis.
  void callBid(BidAction action) {
    _choiceMode = null;
    _choiceValue = null;
    _setRound(placeBid(_round, seats.me, action));
  }

  /// Valide l'annonce construite dans le panneau (valeur + atout).
  void announce() {
    final mode = _choiceMode;
    final value = _choiceValue;
    if (mode == null || value == null) return;
    callBid(ValueBid(value, mode));
  }

  void playHuman(String cardId) {
    final next = playCard(_round, seats.me, cardId);
    if (!identical(next, _round)) Sounds.play(Sfx.place);
    _setRound(next);
  }

  /// Ferme le récapitulatif et donne la manche suivante.
  void nextRound() {
    _summary = null;
    _clearCallFx();
    Sounds.playDeal(32);
    _setRound(dealRound(nextSeat(_round.dealer), _random));
  }

  /// Nouvelle partie complète, même cible.
  void restart() {
    _match = newMatch(target);
    _summary = null;
    _choiceMode = null;
    _choiceValue = null;
    _clearCallFx();
    Sounds.playDeal(32);
    _setRound(dealRound(firstDealer, _random));
  }

  void _setRound(RoundState next) {
    if (identical(next, _round)) return;
    final prev = _round;
    _round = next;
    _queueCallFx(prev, next);
    final haptic = coincheHaptic(prev, next, seats.me);
    if (haptic != null) GameHaptics.play(haptic);
    _reschedule();
    notifyListeners();
  }

  /// Une annonce vient d'être posée par le siège qui jouait pendant l'enchère :
  /// on la met en file pour l'animer sur sa place (#2102).
  void _queueCallFx(RoundState prev, RoundState next) {
    final seat = prev.turn;
    if (prev.phase != CoinchePhase.bidding || seat == null) return;
    final action = next.calls[seat];
    if (action == null) return;
    _callFxQueue.add(CallFx(id: ++_fxSerial, seat: seat, action: action));
    _pumpCallFx();
  }

  /// Lance l'animation suivante si aucune n'est en cours.
  void _pumpCallFx() {
    if (_activeFx != null || _callFxQueue.isEmpty) return;
    _activeFx = _callFxQueue.removeAt(0);
    _fxTimer = Timer(callFxDuration, _endCallFx);
  }

  void _endCallFx() {
    _fxTimer = null;
    _activeFx = null;
    _pumpCallFx();
    if (!_disposed) notifyListeners();
  }

  void _clearCallFx() {
    _callFxQueue.clear();
    _activeFx = null;
    _fxTimer?.cancel();
    _fxTimer = null;
  }

  /// Équivalent des useEffect de CoincheGameScreen : un seul minuteur actif à la fois,
  /// reprogrammé après chaque changement d'état.
  void _reschedule() {
    _timer?.cancel();
    _timer = null;
    if (_disposed || _dealing) return;
    final round = _round;

    switch (round.phase) {
      case CoinchePhase.bidding:
        final turn = round.turn;
        // Seuls les bots sont joués ici : un joueur distant envoie ses coups.
        if (turn == null || !seats.isBot(turn.index)) return;
        _timer = Timer(const Duration(milliseconds: 900), () {
          final profile = _profiles[turn] ?? CoincheProfile.equilibre;
          final counter = chooseCounterBid(_round, turn, aiLevel, profile);
          final action = counter is PassBid
              ? chooseBid(_round, turn, aiLevel, profile)
              : counter;
          _setRound(placeBid(_round, turn, action));
        });
        break;
      case CoinchePhase.playing:
        if (round.trick.length == 4) {
          _timer = Timer(collectDelayFor(round), () {
            _setRound(collectTrick(_round));
          });
          return;
        }
        final turn = round.turn;
        if (turn == null) return;
        if (turn == seats.me) {
          final cards = round.hands[seats.me]!;
          if (cards.length == 1) {
            _timer = Timer(lastCardDelay, () => playHuman(cards.first.id));
          }
          return;
        }
        if (!seats.isBot(turn.index)) return;
        _timer = Timer(const Duration(milliseconds: 900), () {
          _setRound(
            playCard(
              _round,
              turn,
              chooseCard(_round, turn, randomPlay, _random, aiLevel),
            ),
          );
        });
        break;
      case CoinchePhase.done:
        if (_summary != null) return;
        _timer = Timer(const Duration(milliseconds: 1200), () {
          final result = scoreRound(_round);
          if (result == null) return;
          _match = applyRound(_match, result);
          _summary = result;
          final winner = _match.winner;
          if (winner != null) GameHaptics.end(won: winner == seats.myTeam);
          notifyListeners();
        });
        break;
      case CoinchePhase.redeal:
        _timer = Timer(const Duration(milliseconds: 1200), () {
          Sounds.playDeal(32);
          _setRound(dealRound(nextSeat(_round.dealer), _random));
        });
        break;
    }
  }

  @override
  Map<String, dynamic>? snapshot() => _match.winner != null
      ? null
      : {
          'match': _match.toJson(),
          'round': _round.toJson(),
          if (_avatarIds != null) 'avatars': _avatarIds,
        };

  @override
  void applySnapshot(Map<String, dynamic> json) {
    _match = CoincheMatch.fromJson(json['match'] as Map<String, dynamic>);
    _round = RoundState.fromJson(json['round'] as Map<String, dynamic>);
    final saved = (json['avatars'] as List<dynamic>?)?.cast<String>().toList();
    if (saved != null && saved.length == Seat.values.length) {
      // Le joueur garde l'avatar de son profil s'il est déjà connu.
      final mine = _avatarIds?[seats.local] ?? saved[seats.local];
      _avatarIds = [...saved]..[seats.local] = mine;
    }
    _clearCallFx();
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
    _fxTimer?.cancel();
    _fxTimer = null;
    super.dispose();
  }
}

/// Vibration d'un changement de donne (#2320) : contre de n'importe qui, annonce et
/// carte du joueur local ([me]), pli gagné par son équipe.
Haptic? coincheHaptic(RoundState prev, RoundState next,
    [Seat me = Seat.south]) {
  final seat = prev.turn;
  if (prev.phase == CoinchePhase.bidding && seat != null) {
    final call = next.calls[seat];
    if (call is ContreBid || call is SurcoincheBid) return Haptic.special;
    return seat == me && call != null ? Haptic.select : null;
  }
  final winner = next.lastWinner;
  if (prev.trick.length == 4 && next.trick.isEmpty && winner != null) {
    return teamOf(winner) == teamOf(me) ? Haptic.capture : null;
  }
  return seat == me && next.trick.length > prev.trick.length
      ? Haptic.place
      : null;
}
