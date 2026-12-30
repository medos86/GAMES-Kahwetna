import 'dart:math' as math;

import '../../widgets/round_end_reveal.dart';

import 'package:material_ui/material_ui.dart';

import 'package:flutter/foundation.dart' show ValueListenable;

import '../../core/audio/sounds.dart';
import '../../core/avatars/avatar_catalog.dart';
import '../../core/avatars/game_avatars.dart';
import '../../core/layout/device_metrics.dart';
import '../../game/coinche.dart';
import '../../game/table_seats.dart';
import 'coinche_seats.dart';
import 'coinche_bidder_badge.dart';
import 'coinche_call_stamp.dart';
import 'coinche_contract_label.dart';
import 'coinche_layout.dart';
import '../../core/i18n/app_language.dart';
import '../../core/theme/game_style.dart';
import '../../core/menu/menu_models.dart';
import 'coinche_card_view.dart';
import 'coinche_throw_motion.dart';
import 'coinche_bid_summary.dart';
import 'coinche_controller.dart';
import 'coinche_opponent_names.dart';
import 'coinche_frame_gauge.dart';
import 'coinche_round_meter.dart';
import '../../core/services/ad_free_service.dart';
import '../../core/services/profile_store.dart';
import '../../core/services/game_end_watcher.dart';
import '../../core/services/interstitial_service.dart';
import '../../core/services/game_end_sequence.dart';
import '../../core/theme/comic_palette.dart';
import '../../widgets/turn_avatar.dart';
import 'coinche_avatars.dart';
import 'coinche_reactions.dart';
import '../../widgets/game_reactions.dart';
import '../../widgets/comic/comic_panel.dart';
import '../../widgets/exit_guard.dart';
import '../../widgets/game_rays_background.dart';
import '../../widgets/game_scaffold.dart';
import '../../core/services/saved_game_store.dart';
import '../../widgets/resume_game.dart';
import '../../widgets/difficulty_chip.dart';
import '../../widgets/game_scores_dialog.dart';
import '../../widgets/trophy_badge.dart';
import '../../widgets/dialog_button.dart';
import '../../widgets/round_result_panel.dart';
import '../../widgets/game_end_card.dart';
import '../../widgets/game_header.dart';
import '../../widgets/card_flight.dart';
import '../../widgets/card_motion.dart';
import '../../core/stats/game_result_mapping.dart';
import '../stats/game_stats_entry.dart';

part 'coinche_parts/coinche_score.dart';
part 'coinche_parts/coinche_table.dart';
part 'coinche_parts/coinche_bid_panel.dart';
part 'coinche_parts/coinche_footer_summary.dart';
part 'coinche_parts/coinche_corners.dart';

const _frameColor = ComicPalette.ink;
const _creamColor = Color(0xFFFFF8E7);
const _inkColor = Color(0xFF20284B);
const _goldColor = Color(0xFFFFE16B);

String _teamLabel(Team team, Team us) => team == us ? 'Nous' : 'Eux';

/// Écran de la Coinche (Belote au menu). Logique dans CoincheController et lib/game/coinche.dart.
class CoincheScreen extends StatefulWidget {
  const CoincheScreen({
    super.key,
    required this.difficulty,
    required this.targetScore,
    this.seats = TableSeats.solo,
  });

  final Difficulty difficulty;
  final int targetScore;

  /// Qui est à chaque siège (#2360) ; solo par défaut.
  final TableSeats seats;

  @override
  State<CoincheScreen> createState() => _CoincheScreenState();
}

class _CoincheScreenState extends State<CoincheScreen>
    with CardMotionMixin<CoincheScreen> {
  TableSeats get _table => widget.seats;

  // Avatars des 4 sièges, indexés par Seat (issue #554).
  // Portés par le contrôleur pour être sauvegardés avec la partie (#1027).
  List<String> get _avatarIds =>
      _controller.avatarIds ??
      _table.bySeat([defaultAvatar.id, ...tableAiAvatarIds]);

  // Prénoms tirés au hasard tant que les avatars ne sont pas connus (#770).
  late final Map<Seat, String> _fallbackNames = {
    for (final e in pickCoincheOpponentNames(math.Random()).entries)
      _table.seatOnScreen(e.key): e.value,
  };

  // Prénoms des adversaires : pseudo fixe de l'avatar de chaque siège (#770).
  Map<Seat, String> get _seatNames {
    final ids = _controller.avatarIds;
    if (ids == null) return _fallbackNames;
    return {
      for (final seat in Seat.values)
        if (seat != _table.me) seat: pseudoForAvatar(ids[seat.index]),
    };
  }

  // Pseudo du joueur local, tiré du profil local, « Toi » par défaut (#838).
  String _myName = 'Toi';

  late final CoincheController _controller = CoincheController(
    // Seule la partie solo est sauvegardée sur l'appareil.
    store: _table.isSolo ? const SharedPreferencesSavedGameStore() : null,
    seats: _table,
    target: widget.targetScore,
    difficulty: widget.difficulty,
  );
  final ValueListenable<bool> _adFree = AdFreeService.instance.active;
  final GameEndSequence _endSeq = GameEndSequence();
  final GameReactions _reactions = GameReactions();
  late final GameEndWatcher _endWatcher = GameEndWatcher(
    isEnded: () => _controller.match.winner != null,
    onEnded: () {
      recordGameEnd(
        coincheRecord(
          winner: _controller.match.winner,
          scores: _controller.match.scores,
          us: _table.myTeam,
          difficulty: widget.difficulty.name,
          at: DateTime.now(),
        ),
      );
      _endSeq.arm(InterstitialService.instance.onGameFinished);
    },
  );

  // Mouvements animés (#266) : donne, jeu, pli ramassé, pour toutes les places.
  static const _stagger = Duration(milliseconds: 40);
  final Map<String, GlobalKey> _keys = {};
  bool _ready = false;
  bool _restored = false;
  RoundState? _lastRound;

  GlobalKey _key(String name) => _keys.putIfAbsent(name, () => GlobalKey());

  DeviceMetrics get _metrics {
    final size = MediaQuery.sizeOf(context);
    return DeviceMetrics(width: size.width, height: size.height);
  }

  double get _handWidth => _metrics.coincheCardWidth;
  double get _trickWidth => _metrics.coincheCardWidth * coincheTrickScale;
  double get _seatWidth => _trickWidth * 0.6;

  @override
  void initState() {
    super.initState();
    InterstitialService.instance.preload();
    loadGameAvatars(seats: 4).then((ids) {
      if (mounted) _controller.seatAvatars(ids);
    });
    loadProfile().then((profile) {
      if (mounted && profile.name.trim().isNotEmpty) {
        setState(() => _myName = profile.name.trim());
      }
    });
    _controller.addListener(_endWatcher.check);
    _controller.addListener(_onChanged);
    _reactions.watch(_controller, () => _controller.round, coincheReactions);
    _controller.restore().then((_) {
      if (!mounted) return;
      _ready = true;
      _lastRound = _controller.round;
      if (!_restored) _distribute();
      offerResume(context, _controller);
    });
    _adFree.addListener(_onAdFreeChanged);
  }

  @override
  void dispose() {
    Sounds.cancelDeal();
    _endSeq.dispose();
    _adFree.removeListener(_onAdFreeChanged);
    _controller.removeListener(_endWatcher.check);
    _controller.removeListener(_onChanged);
    _reactions.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _onAdFreeChanged() {
    if (mounted) setState(() {});
  }

  /// Rectangle d'une carte de largeur [width] centrée sur [rect].
  Rect _cardBox(Rect rect, double width) =>
      Rect.fromCenter(center: rect.center, width: width, height: width * 1.4);

  /// Place d'une place (chip du siège, ou la main pour le joueur) pour une carte.
  Rect? _seatBox(Seat seat, double width) {
    final rect = rectOfKey(_key('seat:${seat.name}'));
    return rect == null ? null : _cardBox(rect, width);
  }

  /// Tout mouvement de carte : donne, cartes jouées, pli ramassé (#266).
  void _onChanged() {
    final round = _controller.round;
    final before = _lastRound;
    if (identical(round, before)) return;
    if (!_ready) {
      _restored = true;
      return;
    }
    _lastRound = round;
    if (before == null) return;
    if (round.dealer != before.dealer ||
        before.phase == CoinchePhase.done ||
        before.phase == CoinchePhase.redeal) {
      _distribute();
      return;
    }
    _flyPlayed(before, round);
    _flyCollected(before, round);
  }

  /// Carte posée sur le tapis : depuis la main (joueur) ou la place (adversaire).
  void _flyPlayed(RoundState before, RoundState now) {
    final known = {for (final play in before.trick) play.card.id};
    final width = _trickWidth;
    final flights = <CardFlight>[];
    for (final play in now.trick) {
      final id = play.card.id;
      if (known.contains(id)) continue;
      final seatName = 'seat:${play.seat.name}';
      final originName = play.seat == _table.me ? 'hand:$id' : seatName;
      final origin = rectOfKey(_key(originName));
      if (origin == null) continue;
      final trump = coincheIsTrump(play.card, now.contract);
      flights.add(
        CardFlight(
          from: _cardBox(origin, width),
          to: () => rectOfKey(_key('trick:$id')),
          frameChild: (rect, t) => coincheThrowFrame(
            rect: rect,
            t: t,
            card: play.card,
            width: width,
            trump: trump,
          ),
          landingId: id,
        ),
      );
    }
    flyAfterRender(flights);
  }

  /// Pli ramassé : les quatre cartes rejoignent la place du gagnant.
  void _flyCollected(RoundState before, RoundState now) {
    final winner = now.lastWinner;
    if (before.trick.length != 4 || now.trick.isNotEmpty || winner == null) {
      return;
    }
    final width = _trickWidth;
    final flights = <CardFlight>[];
    for (final play in before.trick) {
      final from = rectOfKey(_key('trick:${play.card.id}'));
      if (from == null) continue;
      flights.add(
        CardFlight(
          from: from,
          to: () => _seatBox(winner, width),
          child: CoincheCardView(width: width, card: play.card),
          delay: _stagger * flights.length,
        ),
      );
    }
    flyAfterRender(flights);
  }

  /// Donne : pour chaque tour, une carte à chaque place (la tienne face visible).
  void _distribute() {
    final table = rectOfKey(_key('table'));
    if (table == null) return;
    // Rien ne joue ni ne s'annonce tant que les cartes n'ont pas atterri (#2110).
    _controller.setDealing(true);
    final round = _controller.round;
    final handWidth = _handWidth;
    final origin = _cardBox(table, handWidth);
    final mine = _controller.hand;
    final others = [
      for (final screen in const [Seat.north, Seat.west, Seat.east])
        _table.seatOnScreen(screen),
    ];
    var rounds = mine.length;
    for (final seat in others) {
      rounds = math.max(rounds, round.hands[seat]!.length);
    }
    final flights = <CardFlight>[];
    for (var k = 0; k < rounds; k++) {
      final delay = coincheDealStep * k;
      if (k < mine.length) {
        final card = mine[k];
        flights.add(
          CardFlight(
            from: origin,
            to: () => rectOfKey(_key('hand:${card.id}')),
            child: CoincheCardView(width: handWidth, card: card),
            delay: delay,
            duration: coincheDealDuration,
            curve: coincheDealCurve,
            landingId: card.id,
          ),
        );
      }
      for (final seat in others) {
        if (k >= round.hands[seat]!.length) continue;
        flights.add(
          CardFlight(
            from: origin,
            to: () => _seatBox(seat, _seatWidth),
            child: CoincheCardView(width: _seatWidth),
            delay: delay,
            duration: coincheDealDuration,
            curve: coincheDealCurve,
          ),
        );
      }
    }
    flyAfterRender(
      flights,
      onSettled: () {
        if (mounted) _controller.setDealing(false);
      },
    );
  }

  /// Annonce de fin de manche (#2249) : victoire ou défaite de l'équipe du joueur.
  String _endBurst(CoincheController c) {
    final winner = c.match.winner;
    final us = _table.myTeam;
    if (winner != null) return winner == us ? t('endWon') : t('endLost');
    final summary = c.summary!;
    final ours = teamOf(summary.contract.seat) == us;
    return summary.made == ours ? t('endWon') : t('endLost');
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final metrics = DeviceMetrics(width: size.width, height: size.height);

    return ExitGuard(
      skipConfirm: () => _controller.match.winner != null,
      child: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) {
          final c = _controller;
          return ReactionScope(
            reactions: _reactions,
            child: GameScaffold(
              showAd: !_adFree.value,
              // Fond rayons propre à la Belote (#807).
              background: const GameRaysBackground(gameName: 'Belote'),
              overlays: [
                if (c.summary != null)
                  Positioned.fill(
                    child: RoundEndReveal(
                      key: ObjectKey(c.summary),
                      burst: _endBurst(c),
                      hold: const Duration(milliseconds: 600),
                      onRevealed: _endSeq.boardSettled,
                      child: _SummaryDialog(
                        revealed: _endSeq.revealed,
                        controller: c,
                        avatarIds: _avatarIds,
                        onMenu: () => Navigator.of(context).maybePop(),
                      ),
                    ),
                  ),
              ],
              child: Padding(
                padding: coincheTablePadding,
                child: Column(
                  children: [
                    _Header(controller: c, difficulty: widget.difficulty),
                    const SizedBox(height: 8),
                    Expanded(
                      child: _Table(
                        controller: c,
                        cardWidth: metrics.coincheCardWidth * coincheTrickScale,
                        keyOf: _key,
                        landing: landing,
                        avatarIds: _avatarIds,
                        seatNames: _seatNames,
                        me: _myName,
                        // Main du joueur dans le même tapis (#838).
                        footer: _HandFooter(
                          controller: c,
                          // Cartes du joueur agrandies (#831).
                          cardWidth:
                              metrics.coincheCardWidth * coincheHandScale,
                          keyOf: _key,
                          landing: landing,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// En-tête
// ---------------------------------------------------------------------------
