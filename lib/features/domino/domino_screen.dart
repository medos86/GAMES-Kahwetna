import 'dart:async';
import 'dart:math' as math;

import '../../widgets/round_end_reveal.dart';
import '../../core/audio/sounds.dart';
import '../../core/multiplayer/domino_move_sync.dart';
import 'domino_info.dart';
import 'domino_end_gif.dart';

import 'package:material_ui/material_ui.dart';

import '../../core/theme/comic_palette.dart';
import '../../core/theme/scoba_palette.dart';
import '../../core/theme/domino_palette.dart';

import 'package:flutter/foundation.dart' show ValueListenable;

import '../../core/layout/device_metrics.dart';
import '../../core/i18n/app_language.dart';
import '../../core/strings.dart';
import '../../widgets/game_scores_dialog.dart';
import '../../widgets/card_flight.dart';
import '../../widgets/player_ring.dart';
import '../../widgets/card_motion.dart';
import '../../game/common.dart';
import '../../game/domino.dart';
import '../../widgets/pressable.dart';
import '../../widgets/texture_patterns.dart';
import '../../core/menu/menu_models.dart';
import 'domino_controller.dart';
import 'domino_reactions.dart';
import 'domino_state_effects.dart';
import '../../widgets/game_reactions.dart';
import 'domino_round_stats.dart';
import 'domino_tiles.dart';
import '../../core/services/ad_free_service.dart';
import '../../core/services/game_end_watcher.dart';
import '../../core/services/interstitial_service.dart';
import '../../core/services/game_end_sequence.dart';
import '../../widgets/exit_guard.dart';
import '../../widgets/forfeit_dialog.dart';
import '../../core/services/saved_game_store.dart';
import '../../widgets/resume_game.dart';
import '../../widgets/difficulty_chip.dart';
import '../../widgets/trophy_badge.dart';
import '../../widgets/game_header.dart';
import '../../core/avatars/avatar_catalog.dart';
import '../../core/avatars/game_avatars.dart';
import '../../widgets/turn_avatar.dart';
import '../../widgets/game_scaffold.dart';
import '../../widgets/dialog_button.dart';
import '../../widgets/round_result_panel.dart';
import '../../widgets/game_end_card.dart';
import '../../widgets/game_rays_background.dart';
import '../../widgets/pulse_glow.dart';
import '../../core/stats/game_record.dart';
import '../../core/stats/game_result_mapping.dart';
import '../stats/game_stats_entry.dart';
import '../../widgets/score_pill.dart';

part 'domino_parts/domino_header_score.dart';
part 'domino_parts/domino_table.dart';
part 'domino_parts/domino_hand_footer.dart';
part 'domino_parts/domino_overlay.dart';
part 'domino_parts/domino_motion.dart';

/// Écran de jeu Domino (DominoGameScreen.tsx).
/// Sauvegarde locale de la partie contre l'IA ; aucune en ligne (#2079).
SavedGameStore? _localStoreFor(DominoOnlineMatch? match) {
  return match == null ? const SharedPreferencesSavedGameStore() : null;
}

class DominoScreen extends StatefulWidget {
  const DominoScreen({
    super.key,
    required this.difficulty,
    required this.targetScore,
    this.mode = DominoMode.aide,
    this.online,
  });

  final Difficulty difficulty;
  final int targetScore;
  final DominoMode mode;

  /// Partie en ligne (#2079) : null pour une partie contre l'IA.
  final DominoOnlineMatch? online;

  @override
  State<DominoScreen> createState() => _DominoScreenState();
}

class _DominoScreenState extends State<DominoScreen>
    with CardMotionMixin<DominoScreen> {
  // Avatars [joueur, adversaire] (issue #555) ; 0 = joueur.
  List<String> _avatarIds = [defaultAvatar.id, 'lion'];

  late final DominoController _controller = DominoController(
    // Une partie en ligne ne touche pas à la sauvegarde de la partie locale.
    store: _localStoreFor(widget.online),
    online: widget.online,
    targetScore: widget.targetScore,
    difficulty: widget.difficulty,
    mode: widget.mode,
  );
  final ValueListenable<bool> _adFree = AdFreeService.instance.active;
  // Ancrages à l'écran (pioche, mains, pierres) : les vols partent et arrivent sur ces repères (#1379).
  final Map<String, GlobalKey> _keys = {};
  GlobalKey _key(String name) => _keys.putIfAbsent(name, () => GlobalKey());
  // Dernier état vu : compare chaque changement pour savoir quelle pierre animer (#1379).
  DominoState? _motionGame;
  final GameEndSequence _endSeq = GameEndSequence();
  late final GameEndWatcher _endWatcher = GameEndWatcher(
    isEnded: () => _controller.game.matchWinner != null,
    onEnded: () {
      recordGameEnd(dominoRecord(
        matchWinner: _controller.game.matchWinner,
        scores: _controller.game.scores,
        difficulty: widget.difficulty.name,
        at: DateTime.now(),
      ));
      _endSeq.arm(InterstitialService.instance.onGameFinished);
    },
  );

  final GameReactions _reactions = GameReactions();

  StreamSubscription<String?>? _forfeitSub;
  bool _forfeited = false;

  /// La salle annonce un forfait : prévient le joueur puis revient au menu.
  Future<void> _onForfeit(String? winnerUid) async {
    final match = widget.online!;
    if (winnerUid == null ||
        _forfeited ||
        match.roomState.matchWinner != null) {
      return;
    }
    _forfeited = true;
    // Sans attendre : l'annonce ne doit pas dépendre du réseau.
    unawaited(match.stop());
    if (!mounted) return;
    await showForfeitDialog(context, won: winnerUid == match.myUid);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  void initState() {
    super.initState();
    _reactions.watch(_controller, () => _controller.game, dominoReactions);
    InterstitialService.instance.preload();
    loadGameAvatars(seats: 2).then((ids) {
      if (mounted) setState(() => _avatarIds = ids);
    });
    _motionGame = _controller.game;
    _controller.addListener(_endWatcher.check);
    _controller.addListener(_onGameChanged);
    if (widget.online != null) {
      widget.online!.start();
      _forfeitSub = widget.online!.forfeitWinner?.listen(
        _onForfeit,
        onError: (Object error) => debugPrint('Suivi du forfait ($error)'),
      );
    } else {
      _controller.restore().then((_) {
        _motionGame = _controller.game;
        if (mounted) offerResume(context, _controller);
      });
    }
    Sounds.preload().then((_) => Sounds.play(Sfx.draw));
    _adFree.addListener(_onAdFreeChanged);
  }

  @override
  void dispose() {
    _forfeitSub?.cancel();
    final match = widget.online;
    // Sortie en cours de partie : forfait pour l'adversaire.
    if (match != null && !_forfeited && match.roomState.matchWinner == null) {
      recordGameEnd(abandonedRecord(
        game: 'domino',
        difficulty: widget.difficulty.name,
        mode: kStatsModeOnline,
        at: DateTime.now(),
      ));
      unawaited(match.leave?.call());
    }
    _reactions.dispose();
    _endSeq.dispose();
    _adFree.removeListener(_onAdFreeChanged);
    _controller.removeListener(_endWatcher.check);
    _controller.removeListener(_onGameChanged);
    _controller.dispose();
    super.dispose();
  }

  void _onAdFreeChanged() {
    if (mounted) setState(() {});
  }

  /// Lance le vol de chaque pierre piochée. Les positions sont lues ici, avant la reconstruction.
  void _onGameChanged() {
    final prev = _motionGame;
    final next = _controller.game;
    _motionGame = next;
    if (prev == null || identical(prev, next)) return;
    final flights = <CardFlight>[];
    for (final motion in dominoMotions(prev, next)) {
      final flight = switch (motion) {
        DominoDraw() => _drawFlight(motion),
        DominoPlace() => _placeFlight(motion),
      };
      if (flight != null) flights.add(flight);
    }
    if (flights.isNotEmpty) flyAfterRender(flights);
  }

  /// Rect d'une pierre adverse (taille d'une pierre, pas de toute la zone) ; null si la zone n'est pas affichée.
  Rect? _oppTileRect() {
    final zone = rectOfKey(_key('opp'));
    if (zone == null) return null;
    return dominoOpponentFlightRect(zone, rectOfKey(_key('pile')));
  }

  /// Pierre piochée : un dos part de la pioche vers la main du joueur, ou vers la zone adverse.
  /// Le dos garde ses proportions (échelle uniforme). Le dos adverse reste compté hors de la
  /// main jusqu'à l'arrivée : sinon deux pierres s'affichent en même temps.
  CardFlight? _drawFlight(DominoDraw motion) {
    final from = rectOfKey(_key('pile'));
    if (from == null) return null;
    final isPlayer = motion.player == Player.player;
    final id = motion.tileId;
    // Face connue seulement pour le joueur : elle se révèle en plein vol (#2203).
    final inHand = isPlayer
        ? _controller.game.hands[Player.player]!.where((tile) => tile.id == id)
        : const Iterable<DominoTile>.empty();
    final tile = inHand.isEmpty ? null : inHand.first;
    final to = () => isPlayer ? _handRect(id) : _oppTileRect();
    return CardFlight(
      from: from,
      to: to,
      frameChild: (rect, t) {
        final target = to() ?? rect;
        final angle = dominoFlipAngle(t);
        final front = tile != null && t >= 0.5;
        return dominoFlightFrame(
          fromSize: from.size,
          t: t,
          endScale: dominoFlightEndScale(
            from: from.size,
            to: target,
            turned: false,
          ),
          turn: 0,
          lift: from.height * 0.5,
          face: (size) => KeyedSubtree(
            key: ValueKey('fly-$id'),
            child: Transform(
              alignment: Alignment.center,
              transform: Matrix4.identity()
                ..setEntry(3, 2, 0.001)
                ..rotateY(angle),
              child: front
                  ? DominoFace(
                      first: tile.a,
                      second: tile.b,
                      width: size.width,
                      height: size.height,
                      horizontal: size.width > size.height,
                    )
                  : const DominoBack(),
            ),
          ),
        );
      },
      duration: dominoDrawDuration,
      curve: Curves.easeOutCubic,
      // La pierre du joueur reste invisible dans la main ; le dos adverse est retiré du compte.
      landingId: isPlayer ? id : '$dominoOpponentLandingPrefix$id',
    );
  }

  /// Pierre posée : elle part de sa case dans la main (ou de la zone adverse) vers la chaîne.
  /// Elle garde ses proportions (#1379), décolle en arc et tourne vers l'orientation
  /// exacte de sa case (#2202).
  CardFlight? _placeFlight(DominoPlace motion) {
    final id = motion.tileId;
    final tile = motion.tile;
    final from =
        motion.player == Player.player ? _handRect(id) : _oppTileRect();
    if (from == null) return null;
    Rect? target() => rectOfKey(_key('chain:$id'));
    return CardFlight(
      from: from,
      to: target,
      frameChild: (rect, t) {
        final dest = target() ?? rect;
        final slot = _chainSlot(id);
        final flat = slot != null ? !slot.turn : dest.width > dest.height;
        final endFirst =
            slot == null || slot.turn || !slot.reverse ? tile.left : tile.right;
        return dominoFlightFrame(
          fromSize: from.size,
          t: t,
          endScale: dominoFlightEndScale(
            from: from.size,
            to: dest,
            turned: flat,
          ),
          turn: dominoPlaceTurn(
            flatTarget: flat,
            handTop: tile.a,
            endFirst: endFirst,
          ),
          lift: from.height * 0.6,
          face: (size) => KeyedSubtree(
            key: ValueKey('fly-$id'),
            child: _FlyingTile(tile: tile, size: size),
          ),
        );
      },
      duration: dominoPlaceDuration,
      curve: Curves.easeInOutSine,
      // La pierre reste invisible sur la chaîne jusqu'à l'arrivée.
      landingId: id,
    );
  }

  /// Pierre de la chaîne à sa case d'arrivée : porte son orientation finale (#2202).
  ChainTile? _chainSlot(String id) {
    final widget = _key('chain:$id').currentWidget;
    if (widget is! MaskedSlot) return null;
    final child = widget.child;
    return child is ChainTile ? child : null;
  }

  /// Case de la pierre dans la main ; à défaut (hors écran, pas encore construite) la main entière.
  Rect? _handRect(String id) =>
      rectOfKey(_key('hand:$id')) ?? rectOfKey(_key('hand'));

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final metrics = DeviceMetrics(width: size.width, height: size.height);
    final unit = metrics.gameUnit;
    final sm = size.width >= 640;
    // Petit écran (hauteur < 700) : espaces verticaux réduits pour tenir.
    final compact = size.height < 700;

    return ExitGuard(
      skipConfirm: () => _controller.game.matchWinner != null,
      child: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) {
          final game = _controller.game;
          final idle = game.roundWinner == null;
          final playerTurn = game.turn == Player.player && idle;
          final opponentTurn = game.turn == Player.opponent && idle;
          return ReactionScope(
            reactions: _reactions,
            child: GameScaffold(
              showAd: !_adFree.value,
              // Trames du fond : points 4px (opacité 0.2) et rayures verticales 11px (opacité 0.1 × 0.2).
              // Fond rayons propre au Domino (#806).
              background: const GameRaysBackground(gameName: 'Domino'),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
                child: Column(
                  children: [
                    _Header(
                      difficulty: widget.difficulty,
                      unit: unit,
                      round: game.round,
                      target: game.targetScore,
                      info: DominoInfoPlates(game: game),
                      onMenu: () => Navigator.of(context).maybePop(),
                      onScores: () => showGameScores(
                        context,
                        target: game.targetScore,
                        difficulty: widget.difficulty,
                        rows: [
                          GameScoreRow(
                            label: t('you'),
                            value: game.scores[Player.player]!,
                            rounds: [
                              for (final r in game.roundHistory)
                                r[Player.player]!,
                            ],
                          ),
                          GameScoreRow(
                            label: t('opponent'),
                            value: game.scores[Player.opponent]!,
                            rounds: [
                              for (final r in game.roundHistory)
                                r[Player.opponent]!,
                            ],
                          ),
                        ],
                        onStats: () => openGameStats(
                          context,
                          game: 'domino',
                          title: 'Domino',
                        ),
                      ),
                    ),
                    // Paysage : espacement réduit pour tenir dans la hauteur (#344).
                    SizedBox(
                      height: sm ? unit * 0.25 : (compact ? unit * 0.5 : unit),
                    ),
                    Expanded(
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Container(
                            key: const ValueKey('domino-felt'),
                            margin: EdgeInsets.fromLTRB(
                              4,
                              compact ? 2 : 6,
                              4,
                              compact ? 2 : 6,
                            ),
                            padding: EdgeInsets.all(compact ? 2 : 6),
                            decoration: BoxDecoration(
                              color: ComicPalette.tableWood,
                              borderRadius: BorderRadius.circular(22),
                              border: Border.all(color: Colors.black, width: 3),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(16),
                              child: DecoratedBox(
                                decoration: ScobaPalette.tapisPremiumDecoration,
                                child: Column(
                                  children: [
                                    SizedBox(
                                      height:
                                          unit * (sm || compact ? 0.2 : 0.6),
                                    ),
                                    DominoPassEffect(
                                      game: game,
                                      seat: Player.opponent,
                                      child: DominoEndNearGlow(
                                        active: dominoNearEnd(
                                            game, Player.opponent),
                                        child: _OpponentHand(
                                          key: _key('opp'),
                                          unit: unit,
                                          // Dos adverses encore en vol exclus : pas de pierre en double (#1379).
                                          count: dominoOpponentShownCount(
                                            game.hands[Player.opponent]!.length,
                                            landing,
                                          ),
                                          seat: _ScoreBox(
                                            label: t('opponentShort'),
                                            value:
                                                game.scores[Player.opponent]!,
                                            color: const Color(0xFFB91C1C),
                                            active: opponentTurn,
                                            unit: unit,
                                            horizontal: true,
                                            avatarId: _avatarIds[
                                                Player.opponent.index],
                                            avatarState: dominoAvatarState(
                                              game,
                                              Player.opponent,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    SizedBox(
                                      height:
                                          unit * (sm || compact ? 0.2 : 0.6),
                                    ),
                                    Expanded(
                                      child: _Table(
                                        unit: unit,
                                        sm: sm,
                                        controller: _controller,
                                        landing: landing,
                                        keyOf: _key,
                                      ),
                                    ),
                                    SizedBox(
                                      height:
                                          unit * (sm || compact ? 0.2 : 0.6),
                                    ),
                                    DominoPassEffect(
                                      game: game,
                                      seat: Player.player,
                                      child: DominoEndNearGlow(
                                        active:
                                            dominoNearEnd(game, Player.player),
                                        child: _Footer(
                                          unit: unit,
                                          sm: sm,
                                          controller: _controller,
                                          landing: landing,
                                          keyOf: _key,
                                          pile: DominoPile(
                                            unit: unit,
                                            count: game.boneyard.length,
                                            bounce: _controller.mustDraw &&
                                                game.boneyard.isNotEmpty,
                                            tileKey: _key('pile'),
                                          ),
                                          seat: _ScoreBox(
                                            label: t('you'),
                                            value: game.scores[Player.player]!,
                                            color: const Color(0xFF047857),
                                            active: playerTurn,
                                            unit: unit,
                                            horizontal: true,
                                            avatarId:
                                                _avatarIds[Player.player.index],
                                            avatarState: dominoAvatarState(
                                              game,
                                              Player.player,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          // Jauge posée sur le cadre, mêmes marges que le tapis.
                          Positioned.fill(
                            left: 4,
                            top: compact ? 2 : 6,
                            right: 4,
                            bottom: compact ? 2 : 6,
                            child: DominoFrameGauge(game: game),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              overlays: [
                if (game.roundWinner != null || game.matchWinner != null)
                  Positioned.fill(
                    child: RoundEndReveal(
                      key: ValueKey('end-${game.round}'),
                      burst: _endBurst(game),
                      hold: const Duration(milliseconds: 1400),
                      onRevealed: _endSeq.boardSettled,
                      child: DominoRoundOverlay(
                        revealed: _endSeq.revealed,
                        game: game,
                        avatarIds: _avatarIds,
                        onNext: _controller.startNextRound,
                        // En ligne, « Rejouer » revient au menu pour relancer un défi.
                        onRestart: widget.online == null
                            ? _controller.restart
                            : () => Navigator.of(context).maybePop(),
                        onMenu: () => Navigator.of(context).maybePop(),
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  /// Annonce de fin de manche (#2249).
  String _endBurst(DominoState game) {
    if (DominoRoundStats(game).endedByBlock) return t('endBlocked');
    final winner = game.matchWinner ?? game.roundWinner;
    return winner == Player.player ? t('endWon') : t('endLost');
  }
}
