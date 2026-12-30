import 'dart:async';

import '../../core/multiplayer/domino_move_sync.dart';
import '../../core/services/persistent_game_controller.dart';
import '../../core/audio/sounds.dart';
import '../../core/feedback/haptics.dart';
import '../../game/common.dart';
import '../../game/domino.dart';
import '../../game/domino_ai.dart';
import '../../core/menu/menu_models.dart';

/// Mode de jeu du Domino.
/// - [aide] (« Aidé ») : la pioche est bloquée tant qu'une pierre est jouable ; après
///   [DominoController.hintDelay] sans jouer, la pierre à poser est signalée.
/// - [defi] (« Défi ») : pioche toujours possible, aucune aide.
enum DominoMode { aide, defi }

/// État et actions d'une partie de Domino (logique de DominoGameScreen.tsx).
/// Les règles restent dans lib/game/ ; ce contrôleur gère le tour de l'IA et la sélection.
class DominoController extends PersistentGameController {
  DominoController({
    required this.targetScore,
    required this.difficulty,
    this.mode = DominoMode.aide,
    RandomDouble? random,
    super.store,
    this.online,
  })  : _random = random,
        _game = online?.viewState ??
            newDominoRound(targetScore: targetScore, random: random),
        super(gameKey: 'domino') {
    // Partie en ligne : les coups passent par la salle, l'IA reste muette (#2079).
    online?.onChanged = _onOnlineChanged;
  }

  /// Partie en ligne (#2079). Null : partie locale contre l'IA.
  final DominoOnlineMatch? online;

  final int targetScore;
  final Difficulty difficulty;
  final DominoMode mode;
  final RandomDouble? _random;

  /// Délai avant d'afficher l'indice en mode [DominoMode.aide].
  static const hintDelay = Duration(seconds: 5);

  DominoState _game;
  String? _selectedTileId;
  // Première pierre posée : la chaîne se déploie autour d'elle (#930).
  String? _openingId;
  Timer? _aiTimer;
  Timer? _hintTimer;
  String? _hintTileId;

  DominoState get game => _game;

  String? get selectedTileId => _selectedTileId;

  String? get openingId => _openingId;

  // Dernière pierre posée : éclairée quand la manche se termine (#2249).
  String? _lastPlacedId;

  String? get lastPlacedId => _lastPlacedId;

  List<DominoTile> get playable => playableTiles(_game, Player.player);

  /// Pierre à poser signalée (mode aidé, après [hintDelay] d'inactivité) ; null sinon.
  String? get hintTileId => _hintTileId;

  /// La pioche (ou le passage) est-elle autorisée maintenant ?
  /// En mode aidé, pas de pioche tant qu'une pierre est jouable.
  bool get canDrawOrPass =>
      _game.turn == Player.player &&
      _game.roundWinner == null &&
      _game.matchWinner == null &&
      (mode == DominoMode.defi || playable.isEmpty) &&
      (playable.isEmpty || _game.boneyard.isNotEmpty);

  DominoTile? get selectedTile {
    for (final tile in _game.hands[Player.player]!) {
      if (tile.id == _selectedTileId) return tile;
    }
    return null;
  }

  /// Le joueur ne peut rien poser : il doit piocher (ou passer).
  bool get mustDraw =>
      _game.turn == Player.player &&
      _game.roundWinner == null &&
      playable.isEmpty;

  bool get isAiTurn =>
      online == null &&
      _game.turn == Player.opponent &&
      _game.roundWinner == null &&
      _game.matchWinner == null;

  /// Extrémités où la tuile sélectionnée peut se poser (null si rien à proposer).
  ({bool left, bool right})? get chainEnds {
    final tile = selectedTile;
    if (tile == null ||
        _game.turn != Player.player ||
        _game.roundWinner != null) return null;
    return (
      left: canPlace(tile, _game, DominoSide.left),
      right: canPlace(tile, _game, DominoSide.right),
    );
  }

  /// Délai de l'IA selon le niveau (valeurs du source : 1250 / 950 / 650 ms).
  Duration get aiDelay => switch (difficulty) {
        Difficulty.difficile => const Duration(milliseconds: 650),
        Difficulty.moyen => const Duration(milliseconds: 950),
        Difficulty.facile => const Duration(milliseconds: 1250),
      };

  /// Touche une tuile : la pose directement, ou demande le choix de l'extrémité si les deux conviennent.
  void tapTile(DominoTile tile) {
    if (_game.turn != Player.player ||
        _game.roundWinner != null ||
        !playable.any((candidate) => candidate.id == tile.id)) {
      return;
    }
    final fitsLeft = canPlace(tile, _game, DominoSide.left);
    final fitsRight = canPlace(tile, _game, DominoSide.right);
    if (_game.chain.isNotEmpty &&
        fitsLeft &&
        fitsRight &&
        _game.leftEnd != _game.rightEnd) {
      _selectedTileId = _selectedTileId == tile.id ? null : tile.id;
      notifyListeners();
      return;
    }
    _selectedTileId = null;
    _play(tile.id, fitsRight ? DominoSide.right : DominoSide.left);
  }

  /// Pose la tuile sélectionnée à l'extrémité choisie.
  void playSelected(DominoSide side) {
    final id = _selectedTileId;
    if (id == null) return;
    _selectedTileId = null;
    _play(id, side);
  }

  /// Pose une pierre : localement, ou par la salle en ligne (refus signalé par la pierre).
  void _play(String tileId, DominoSide side) {
    final match = online;
    if (match == null) {
      _update(playDomino(_game, Player.player, tileId, side));
      return;
    }
    unawaited(
      match.play(tileId, side).then(
        (reason) {
          if (reason != null) flagInvalid(tileId);
        },
        // Envoi échoué : le coup a été annulé, on le signale.
        onError: (Object _) => flagInvalid(tileId),
      ),
    );
  }

  void _onOnlineChanged() {
    final prev = _game;
    _game = online!.viewState;
    _trackOpening(prev, _game);
    if (_game.roundWinner != null) _selectedTileId = null;
    _playSoundFor(prev, _game);
    notifyListeners();
  }

  /// Pioche si aucun coup n'est possible, sinon ne fait rien ; sans pioche disponible, passe.
  void drawOrPass() {
    if (!canDrawOrPass) return;
    final match = online;
    if (match != null) {
      final pending = _game.boneyard.isNotEmpty ? match.draw() : match.pass();
      unawaited(
        pending.then(
          (reason) {
            if (reason != null) flagDrawInvalid();
          },
          onError: (Object _) => flagDrawInvalid(),
        ),
      );
      return;
    }
    _update(
      _game.boneyard.isNotEmpty
          ? drawDomino(_game, Player.player)
          : passDomino(_game, Player.player),
    );
  }

  void startNextRound() {
    final match = online;
    if (match != null) {
      match.nextRound();
      return;
    }
    _selectedTileId = null;
    _update(
      newDominoRound(
        targetScore: targetScore,
        scores: _game.scores,
        round: _game.round + 1,
        starter: _game.roundWinner ?? Player.player,
        random: _random,
        roundHistory: _game.roundHistory,
      ),
    );
  }

  void restart() {
    if (online != null) return;
    _selectedTileId = null;
    _update(newDominoRound(targetScore: targetScore, random: _random));
  }

  /// Pierre refusée : sert à faire trembler la pierre concernée (le compteur change à chaque refus).
  String? invalidTileId;
  int invalidCount = 0;

  /// Pioche refusée : fait trembler le bouton (sans message).
  int drawInvalidCount = 0;

  void flagDrawInvalid() {
    GameHaptics.play(Haptic.invalid);
    drawInvalidCount++;
    notifyListeners();
  }

  void flagInvalid(String tileId) {
    GameHaptics.play(Haptic.invalid);
    invalidTileId = tileId;
    invalidCount++;
    notifyListeners();
  }

  void _update(DominoState next) {
    _playSoundFor(_game, next);
    _trackOpening(_game, next);
    _game = next;
    if (next.roundWinner != null) _selectedTileId = null;
    notifyListeners();
    _scheduleAi();
    _scheduleHint();
  }

  void _trackOpening(DominoState prev, DominoState next) {
    if (next.chain.length > prev.chain.length) {
      final before = {for (final tile in prev.chain) tile.id};
      _lastPlacedId =
          next.chain.firstWhere((tile) => !before.contains(tile.id)).id;
    } else if (next.chain.isEmpty) {
      _lastPlacedId = null;
    }
    if (next.chain.isEmpty) {
      _openingId = null;
    } else if (prev.chain.isEmpty) {
      _openingId = next.chain.first.id;
    }
  }

  /// Mode aidé : après [hintDelay] sans coup du joueur, signale une pierre jouable.
  void _scheduleHint() {
    _hintTimer?.cancel();
    _hintTileId = null;
    if (mode != DominoMode.aide ||
        _game.turn != Player.player ||
        _game.roundWinner != null ||
        _game.matchWinner != null ||
        playable.isEmpty) {
      return;
    }
    _hintTimer = Timer(hintDelay, () {
      _hintTileId = playable.first.id;
      notifyListeners();
    });
  }

  /// Choisit le son selon ce qui a changé entre deux états.
  void _playSoundFor(DominoState prev, DominoState next) {
    final haptic = dominoHaptic(prev, next);
    if (haptic != null) GameHaptics.play(haptic);
    if (next.matchWinner != null && prev.matchWinner == null) {
      Sounds.play(next.matchWinner == Player.player ? Sfx.win : Sfx.lose);
    } else if (next.roundWinner != null && prev.roundWinner == null) {
      Sounds.play(next.roundWinner == Player.player ? Sfx.win : Sfx.lose);
    } else if (next.round != prev.round ||
        (prev.roundWinner != null && next.roundWinner == null)) {
      // Nouvelle manche : distribution des dominos.
      Sounds.play(Sfx.draw);
    } else if (next.chain.length > prev.chain.length) {
      Sounds.play(Sfx.place);
    } else if (next.boneyard.length < prev.boneyard.length) {
      Sounds.play(Sfx.draw);
    } else if (next.turn != prev.turn) {
      Sounds.play(Sfx.pass);
    }
  }

  /// Équivalent du useEffect source : à chaque changement, relance le délai si c'est le tour de l'IA.
  void _scheduleAi() {
    _aiTimer?.cancel();
    if (!isAiTurn) return;
    _aiTimer = Timer(aiDelay, _aiStep);
  }

  void _aiStep() {
    final move = chooseOpponentMove(
      _game,
      level: aiLevelFor(AiLevel.values, difficulty),
    );
    switch (move.action) {
      case DominoAction.play:
        _update(playDomino(_game, Player.opponent, move.tile!.id, move.side!));
      case DominoAction.draw:
        _update(drawDomino(_game, Player.opponent));
      case DominoAction.pass:
        _update(passDomino(_game, Player.opponent));
    }
  }

  @override
  Map<String, dynamic>? snapshot() =>
      _game.matchWinner != null ? null : _game.toJson();

  @override
  void applySnapshot(Map<String, dynamic> json) {
    _game = DominoState.fromJson(json);
    _openingId = null;
  }

  @override
  void startFresh() {
    _scheduleAi();
    _scheduleHint();
  }

  @override
  void newGame() => restart();

  @override
  void dispose() {
    _aiTimer?.cancel();
    _hintTimer?.cancel();
    final match = online;
    if (match != null) {
      match.onChanged = null;
      unawaited(match.stop());
    }
    super.dispose();
  }
}

/// Vibration d'un changement d'état (#2318) : fin de manche, puis les gestes du joueur.
Haptic? dominoHaptic(DominoState prev, DominoState next) {
  final winner = next.matchWinner ?? next.roundWinner;
  if ((next.matchWinner != null && prev.matchWinner == null) ||
      (next.roundWinner != null && prev.roundWinner == null)) {
    return winner == Player.player ? Haptic.win : Haptic.lose;
  }
  if (next.round != prev.round || prev.turn != Player.player) return null;
  if (next.chain.length > prev.chain.length) return Haptic.place;
  if (next.boneyard.length < prev.boneyard.length) return Haptic.draw;
  return null;
}
