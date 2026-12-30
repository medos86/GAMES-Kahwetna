import 'dart:async';

import '../../widgets/round_end_reveal.dart';

import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/avatars/avatar_catalog.dart';
import '../../core/avatars/game_avatars.dart';
import '../../core/audio/sounds.dart';
import '../../core/services/ad_free_service.dart';
import '../../core/services/card_animations.dart';
import '../../core/services/interstitial_service.dart';
import '../../core/services/game_end_sequence.dart';
import '../../widgets/chkobba_showcase_overlay.dart';
import 'chkobba_hand_grey.dart';
import '../../widgets/comic/comic_panel.dart';
import '../../widgets/turn_avatar.dart';
import '../../widgets/player_ring.dart';
import '../../widgets/game_rays_background.dart';
import '../../core/i18n/app_language.dart';
import '../../core/strings.dart';
import '../../widgets/game_scores_dialog.dart';
import '../../widgets/difficulty_chip.dart';
import '../../core/theme/scoba_palette.dart';
import '../../core/theme/comic_palette.dart';
import '../../game/chkobba.dart';
import '../../game/chkobba_showcase.dart';
import '../../game/common.dart';
import '../../core/menu/menu_models.dart';
import 'chkobba_card_face.dart';
import 'chkobba_end_gif.dart';
import 'chkobba_board_logic.dart';
import 'chkobba_controller.dart';
import 'online/online_chkobba_controller.dart';
import 'online/turn_countdown.dart';
import 'chkobba_opponent_name.dart';
import 'chkobba_seat_info.dart';
import 'chkobba_table.dart';
import 'chkobba_shared_rows.dart';
import 'chkobba_table_layout.dart';
import 'chkobba_trophy_board.dart';
import '../../widgets/exit_guard.dart';
import '../../widgets/avatar_view.dart';
import '../../widgets/round_result_panel.dart';
import '../../widgets/game_end_card.dart';
import '../../widgets/game_scaffold.dart';
import '../../core/services/saved_game_store.dart';
import '../../core/services/profile_store.dart';
import '../../widgets/resume_game.dart';
import '../../widgets/trophy_badge.dart';
import '../../widgets/game_header.dart';
import '../../widgets/card_flight.dart';
import '../../widgets/card_motion.dart';
import '../../core/stats/game_result_mapping.dart';
import '../stats/game_stats_entry.dart';
import '../../widgets/score_pill.dart';

part 'chkobba_parts/chkobba_scoreboard.dart';
part 'chkobba_parts/chkobba_table_parts.dart';
part 'chkobba_parts/chkobba_round_cards.dart';

/// Nom du joueur tant que le profil n'est pas lu, ou s'il est vide (#766).
const _fallbackPlayerName = 'Joueur';

/// Écran de jeu de la Chkobba, fidèle à GameScreen.tsx : scores, pioche, tapis, mains,
/// bannière de tour, Haya, choix de prise et récapitulatif de manche.
/// L'IA joue au niveau choisi par le joueur (facile, moyen ou difficile ; révise #1175, issue #1648).
AiLevel chkobbaLevelFor(Difficulty d) => AiLevel.values.byName(d.name);

/// Règle d'affichage de la bannière pub, partagée solo et en ligne (#chkobba-ad).
bool chkobbaShowsAd({required bool adFree}) => !adFree;

class ChkobbaScreen extends StatefulWidget {
  const ChkobbaScreen({
    super.key,
    this.difficulty = Difficulty.difficile,
    required this.targetScore,
    this.demoChoice = false,
    this.initialState,
    this.mode = ChkobbaMode.automatique,
    this.online,
    this.opponentName,
  });

  /// Partie en ligne pilotée par la salle. Null : partie solo locale (IA, sauvegarde).
  final OnlineChkobbaController? online;

  /// Pseudo réel de l'adversaire en ligne (enregistré dans la salle). Null : pseudo
  /// généré à partir de l'avatar, comme en solo.
  final String? opponentName;

  /// Mode de jeu : automatique (un clic = prise) ou manuel (le joueur choisit les cartes).
  final ChkobbaMode mode;

  /// État de départ imposé (tests) : remplace la donne aléatoire.
  final ChkobbaState? initialState;

  /// Niveau de l'IA en solo ; sans effet en ligne.
  final Difficulty difficulty;
  final int targetScore;

  /// Donne fixe du dialogue de choix de prise (`?demo=choice`). Sans effet hors debug.
  final bool demoChoice;

  @override
  State<ChkobbaScreen> createState() => _ChkobbaScreenState();
}

class _ChkobbaScreenState extends State<ChkobbaScreen>
    with CardMotionMixin<ChkobbaScreen> {
  /// Contrôleur solo (IA, sauvegarde) ; null en ligne.
  ChkobbaController? _solo;

  /// Source de la partie affichée : solo ou en ligne (même écran).
  late final ChkobbaBoardLogic _board;
  late final Listenable _listen;

  /// Avatars [joueur, adversaire] (issue #551) ; remplacés une fois le profil lu.
  List<String> _avatarIds = [defaultAvatar.id, 'lion'];

  /// Pseudo du joueur (profil) ; le nom de l'adversaire suit son avatar (#766).
  String _playerName = _fallbackPlayerName;
  String _opponentName = pickOpponentName(math.Random());

  /// En ligne, le pseudo réel de la salle remplace « Vous / Adversaire » (#1887).
  bool get _isOnline => (widget.opponentName ?? '').isNotEmpty;

  @override
  void initState() {
    super.initState();
    final realOpponent = widget.opponentName;
    if (realOpponent != null && realOpponent.isNotEmpty) {
      _opponentName = realOpponent;
    }
    loadGameAvatars(seats: 2).then((ids) {
      if (mounted) {
        setState(() {
          _avatarIds = ids;
          // En ligne, le pseudo réel de la salle prime sur le pseudo d'avatar.
          if (widget.opponentName == null || widget.opponentName!.isEmpty) {
            _opponentName = pseudoForAvatar(ids[1]);
          }
        });
      }
    });
    loadProfile().then((profile) {
      final name = profile.name.trim();
      if (mounted && name.isNotEmpty) setState(() => _playerName = name);
    });
    final online = widget.online;
    if (online != null) {
      _board = online;
      _listen = online;
    } else {
      final solo = ChkobbaController(
        store: const SharedPreferencesSavedGameStore(),
        targetScore: widget.targetScore,
        level: _levelFor(widget.difficulty),
        mode: widget.mode,
        initialState: widget.initialState ??
            (kDebugMode && widget.demoChoice
                ? chkobbaDemoChoiceState(targetScore: widget.targetScore)
                : null),
      );
      _solo = solo;
      _board = solo;
      _listen = solo;
    }
    _snapshotCaptures();
    // Issue #471 : l'interstitiel entre deux parties est préchargé.
    InterstitialService.instance.preload();
    // Faces et dos en cache avant la première donne animée (#1082, comme Rami #1056).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) precacheChkobbaCards(context);
    });
    _listen.addListener(_onChanged);
    final solo = _solo;
    final restored = solo?.restore() ?? Future<void>.value();
    restored.then((_) {
      _snapshotCaptures();
      _ready = true;
      // Partie solo neuve : la donne initiale est animée (#1724 : en ligne, voir ci-dessous).
      if (!_restored && solo != null) _distribute();
      if (mounted && solo != null) offerResume(context, solo);
    });
    // En ligne : la donne initiale part après le premier rendu, quand les cases de la pioche
    // et des mains existent. Lancée plus tôt, elle sort sans rien animer (#1724).
    if (solo == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_restored) _distribute();
      });
    }
  }

  @override
  void dispose() {
    Sounds.cancelDeal();
    _endSeq.dispose();
    _listen.removeListener(_onChanged);
    _solo?.dispose();
    super.dispose();
  }

  // -------------------------------------------------------------------------
  // Captures animées (#238) : les cartes prises volent du tapis vers le tas.
  // -------------------------------------------------------------------------

  final Map<String, GlobalKey> _keys = {};

  /// Carte de la main tenue par le doigt : ses prises s'allument sur le tapis (#923).
  String? _previewId;

  void _setPreview(String? cardId) {
    if (_previewId == cardId) return;
    setState(() => _previewId = cardId);
  }

  GlobalKey _key(String name) => _keys.putIfAbsent(name, () => GlobalKey());

  static const _stagger = Duration(milliseconds: 60);

  /// Vol d'une carte distribuée : même durée que la distribution de Rami (420 ms).
  static const _dealDuration = Duration(milliseconds: 420);
  bool _ready = false;
  bool _restored = false;
  bool _dealPending = false;
  ChkobbaState? _lastGame;
  List<ChkobbaCard> _lastTable = const [];
  List<ChkobbaCard> _lastPlayer = const [];
  List<ChkobbaCard> _lastOpp = const [];
  Map<Player, int> _lastWon = const {};

  void _snapshotCaptures() {
    final game = _board.game;
    _lastGame = game;
    _lastTable = game.table;
    _lastPlayer = game.hands[Player.player] ?? const [];
    _lastOpp = game.hands[Player.opponent] ?? const [];
    _lastWon = {for (final p in Player.values) p: game.won[p]?.length ?? 0};
  }

  /// Lance une action qui donne une nouvelle donne : la distribution est animée.
  void _deal(VoidCallback action) {
    _dealPending = true;
    action();
    _dealPending = false;
  }

  static const _capturePause = Duration(milliseconds: 320);

  /// Durée de la pose de la carte jouée sur la carte prise (#394).
  static const _landDuration = Duration(milliseconds: 300);

  /// Cartes prises encore en vol vers le tas : le compteur ne les compte pas (#354).
  final Set<String> _capturing = {};

  /// Zone du tableau de score : les cartes qui vont au tas s'y enfoncent (#357).
  Rect? _scoreboardRect() => rectOfKey(_key('scoreboard'));

  /// Rotation 3D de l'avatar d'un joueur après une prise (#988), un compteur par joueur.
  final Map<Player, int> _spinTick = {for (final p in Player.values) p: 0};

  /// Une prise : l'avatar tourne une seule fois, une fois toutes les cartes arrivées au tas.
  void _spinAvatar(Player taker, List<Future<void>> arrivals) {
    Future.wait(arrivals).then((_) {
      if (!mounted) return;
      setState(() => _spinTick[taker] = _spinTick[taker]! + 1);
    });
  }

  void _release(String id) {
    if (!mounted) return;
    setState(() => _capturing.remove(id));
  }

  /// Carte jouée : pose sur la carte prise, puis vers le tas (#394).
  Future<void> _landThenPile(
    ChkobbaCard card,
    Rect from,
    Rect landing,
    GlobalKey winnerKey, {
    bool highlight = false,
    Completer<void>? landed,
  }) async {
    try {
      await flyCard(
        context: context,
        from: from,
        to: () => landing,
        child: ChkobbaCardFace(card: card, highlight: highlight),
        duration: _landDuration,
      );
      // Les cartes prises partent d'abord ; la carte jouée est réinsérée en dernier,
      // donc elle reste au-dessus d'elles pendant tout le trajet (#1632).
      if (landed != null && !landed.isCompleted) landed.complete();
      await Future<void>.value();
      await flyCard(
        context: context,
        from: landing,
        to: () => rectOfKey(winnerKey),
        child: ChkobbaCardFace(card: card, highlight: highlight),
        occluder: _scoreboardRect,
      );
    } finally {
      _release(card.id);
    }
  }

  /// Tout mouvement de carte : cartes jouées, captures, donne (#238).
  /// Une capture se lit en deux temps : la carte se pose sur le tapis,
  /// puis la carte et les cartes prises rejoignent le tas du gagnant.
  bool _endNotified = false;
  final GameEndSequence _endSeq = GameEndSequence();

  void _onChanged() {
    final game = _board.game;
    if (identical(game, _lastGame)) return;
    if (!_ready) {
      _restored = true;
      return;
    }
    // Issue #471 : une partie terminée déclenche la politique d'interstitiel, une fois.
    if (game.winner == null) {
      _endNotified = false;
    } else if (!_endNotified) {
      _endNotified = true;
      recordGameEnd(
        chkobbaRecord(
          winner: game.winner,
          scores: game.scores,
          difficulty: widget.difficulty.name,
          at: DateTime.now(),
        ),
      );
      _endSeq.arm(InterstitialService.instance.onGameFinished);
    }
    final beforeTable = _lastTable;
    final beforeWon = _lastWon;
    final beforePlayer = _lastPlayer;
    final beforeOpp = _lastOpp;
    // Prise locale éclairée pendant l'envol (#1632), solo comme en ligne.
    final lit = _board.litCaptureIds;
    _snapshotCaptures();

    Player? taker;
    for (final p in Player.values) {
      if ((game.won[p]?.length ?? 0) > (beforeWon[p] ?? 0)) taker = p;
    }
    final winnerKey = taker == null ? null : _key('won:${taker.name}');
    // Cartes qui arrivent au tas du gagnant : l'avatar tourne quand elles sont toutes arrivées (#988).
    final arrivals = <Future<void>>[];
    bool wonNow(String id) =>
        taker != null && (game.won[taker]?.any((c) => c.id == id) ?? false);

    // Cartes prises : la carte jouée se pose sur la carte du tapis (#394),
    // puis cartes jouées et cartes prises rejoignent le tas du gagnant.
    final gone = [
      for (final card in beforeTable)
        if (game.table.every((t) => t.id != card.id)) card,
    ];
    // Case de la première carte prise : là où la carte jouée se pose.
    final landing =
        gone.isEmpty ? null : rectOfKey(_key('tbl:${gone.first.id}'));
    // Les cartes prises attendent l'atterrissage de la carte jouée (#1632).
    final landed = landing == null ? null : Completer<void>();
    var landingStarted = false;
    if (winnerKey != null) {
      for (final card in gone) {
        final from = rectOfKey(_key('tbl:${card.id}'));
        if (from == null) continue;
        _capturing.add(card.id);
        arrivals.add(
          flyCard(
            context: context,
            from: from,
            to: () => rectOfKey(winnerKey),
            child: ChkobbaCardFace(
              card: card,
              highlight: lit.contains(card.id),
            ),
            delay: landing == null ? _capturePause : Duration.zero,
            after: landed?.future,
            hold: true,
            occluder: _scoreboardRect,
          ).whenComplete(() => _release(card.id)),
        );
      }
    }

    // Cartes jouées (joueur, puis adversaire) : depuis la main ou la zone adverse.
    final stillPlayer = {for (final c in game.hands[Player.player]!) c.id};
    final stillOpp = {for (final c in game.hands[Player.opponent]!) c.id};
    final leaving = [
      for (final c in beforePlayer)
        if (!stillPlayer.contains(c.id)) (c, _key('hand:${c.id}')),
      for (final c in beforeOpp)
        if (!stillOpp.contains(c.id)) (c, _key('opp:${c.id}')),
    ];
    final captures = [
      for (final (card, key) in leaving)
        if (wonNow(card.id) && rectOfKey(key) != null) (card, key),
    ];
    // Position de départ lue maintenant : après le rendu la carte a quitté sa place.
    final plain = <(ChkobbaCard, Rect)>[];
    for (final (card, key) in leaving) {
      final from = rectOfKey(key);
      if (!wonNow(card.id) && from != null) plain.add((card, from));
    }

    for (final (card, key) in captures) {
      final from = rectOfKey(key);
      if (from == null || winnerKey == null) continue;
      _capturing.add(card.id);
      if (landing == null) {
        // Rien à poser : la carte jouée rejoint directement le tas.
        arrivals.add(
          flyCard(
            context: context,
            from: from,
            to: () => rectOfKey(winnerKey),
            child: ChkobbaCardFace(
              card: card,
              highlight: lit.contains(card.id),
            ),
            occluder: _scoreboardRect,
          ).whenComplete(() => _release(card.id)),
        );
        continue;
      }
      landingStarted = true;
      arrivals.add(
        _landThenPile(
          card,
          from,
          landing,
          winnerKey,
          highlight: lit.contains(card.id),
          landed: landed,
        ),
      );
    }
    // Aucune carte jouée ne se pose : les cartes prises peuvent partir tout de suite.
    if (landed != null && !landingStarted && !landed.isCompleted) {
      landed.complete();
    }

    if (taker != null && arrivals.isNotEmpty) _spinAvatar(taker, arrivals);
    // L'adversaire attend l'arrivée de toutes les cartes sur le tas.
    if (arrivals.isNotEmpty) {
      _board.beginMotion();
      unawaited(Future.wait(arrivals).whenComplete(_board.endMotion));
    }

    // Cartes posées sans capture : vers leur case du tapis (après le rendu).
    if (plain.isNotEmpty) {
      final flights = <CardFlight>[];
      for (final (card, from) in plain) {
        final id = card.id;
        flights.add(
          CardFlight(
            from: from,
            to: () => _targetFor(id),
            child: ChkobbaCardFace(card: card),
            delay: _stagger * flights.length,
            curve: Curves.easeOutCubic,
            landingId: id,
          ),
        );
      }
      _board.beginMotion();
      flyAfterRender(flights, onSettled: _board.endMotion);
    }

    // Nouvelle donne (bouton ou redonne automatique en cours de manche) : la distribution est animée.
    final dealt = _board.takeDeal();
    if (_dealPending || dealt) _distribute();
  }

  /// Destination exacte d'une carte : sa case du tapis, ou le tas de celui qui l'a prise.
  Rect? _targetFor(String id) {
    final game = _board.game;
    if (game.table.any((c) => c.id == id)) {
      return rectOfKey(_key('tbl:$id'));
    }
    for (final p in Player.values) {
      if (game.won[p]?.any((c) => c.id == id) ?? false) {
        return rectOfKey(_key('won:${p.name}'));
      }
    }
    return null;
  }

  /// Donne : la pioche envoie les cartes du joueur, puis un dos vers l'adversaire.
  void _distribute() {
    final from = rectOfKey(_key('deck'));
    if (from == null) return;
    // Cases masquées dès le premier rendu de la donne : la carte n'apparaît qu'à l'arrivée du vol (#993).
    final game = _board.game;
    final flights = <CardFlight>[];
    for (final card in game.hands[Player.player]!) {
      flights.add(
        CardFlight(
          from: from,
          to: () => rectOfKey(_key('hand:${card.id}')),
          child: ChkobbaCardFace(card: card),
          delay: _stagger * flights.length,
          duration: _dealDuration,
          curve: Curves.easeOutCubic,
          landingId: card.id,
        ),
      );
    }
    for (final card in game.hands[Player.opponent]!) {
      flights.add(
        CardFlight(
          from: from,
          to: () => rectOfKey(_key('opp:${card.id}')),
          child: const ChkobbaCardBack(),
          delay: _stagger * flights.length,
          duration: _dealDuration,
          curve: Curves.easeOutCubic,
          landingId: card.id,
        ),
      );
    }
    _board.beginMotion();
    flyAfterRender(flights, onSettled: _board.endMotion);
  }

  static AiLevel _levelFor(Difficulty d) => chkobbaLevelFor(d);

  Future<void> _onPlayerCard(String cardId) async {
    _board.tapPlayerCard(cardId);
    final pending = _board.pendingCapture;
    if (pending == null) return;
    final option = await showModalBottomSheet<List<ChkobbaCard>>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => _CapturePicker(options: pending.options),
    );
    if (!mounted) return;
    if (option == null) {
      _board.cancelPendingCapture();
    } else {
      _board.choosePendingCapture(option);
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final columns = size.width < 600 ? 4 : 6;
    // Hauteur de carte : 11 % de l'écran, bornée pour laisser la place au tapis.
    final cardHeight = math.min(math.max(size.height * 0.11, 56.0), 92.0);
    // Fond rayons propre à la Chkobba (#805).
    const background = GameRaysBackground(gameName: 'Chkobba');

    return ListenableBuilder(
      listenable: Listenable.merge([_listen, AdFreeService.instance.active]),
      builder: (context, _) => ExitGuard(
        skipConfirm: () => _board.game.winner != null,
        child: GameScaffold(
          showAd: chkobbaShowsAd(adFree: AdFreeService.instance.active.value),
          background: background,
          child: _buildBoard(context, columns, cardHeight),
        ),
      ),
    );
  }

  Widget _buildBoard(BuildContext context, int columns, double cardHeight) {
    final game = _board.game;
    final summary = _board.roundSummary;
    final over = summary != null;
    final revealed = _board.revealedCardId;
    final canPlay = !over && game.winner == null && game.turn == Player.player;
    final cardWidth = cardHeight * 0.7;
    // Main du joueur agrandie (#chkobba-hand) : lisible sans toucher au tapis.
    final playerHandHeight = chkobbaHandCardHeight(
      MediaQuery.sizeOf(context).height,
    );

    // Emplacements du tapis : au moins 12, multiple du nombre de colonnes (comme TABLE_MIN_SLOTS).
    // Cartes posées au centre du tapis : chaque carte garde sa place tant qu'elle est sur la table.
    final assigned = _board.tableSlots();
    final used = assigned.values.fold<int>(
      0,
      (max, index) => math.max(max, index + 1),
    );
    final slotCount = _roundUp(math.max(12, used), columns);
    final slots = List<Widget?>.filled(slotCount, null);
    // Cartes du tapis que la carte tenue peut prendre : elles s'allument (#923).
    // Mode automatique seulement : en mode manuel, choisir une carte n'allume rien.
    final focusId = widget.mode == ChkobbaMode.manuel
        ? null
        : _board.pendingCapture?.cardId ?? _previewId;
    final targets = chkobbaCaptureTargetIds(game, Player.player, focusId);
    for (final card in game.table) {
      final index = assigned[card.id]!;
      final lit = targets.contains(card.id);
      final manual = widget.mode == ChkobbaMode.manuel;
      slots[index] = MaskedSlot(
        key: _key('tbl:${card.id}'),
        hidden: landing.contains(card.id),
        child: manual
            ? GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _board.tapTableCard(card.id),
                child: ChkobbaCardFace(
                  card: card,
                  highlight: _board.manualTableIds.contains(card.id),
                  ringColor: _missedRing(card.id),
                ),
              )
            : ChkobbaCardFace(
                card: card,
                highlight: lit,
                ringColor: _missedRing(card.id),
              ),
      );
    }

    // Largeur des coins latéraux (#766) : avatar, score et pile tiennent dans cette bande.
    final corner = _cornerWidth(MediaQuery.sizeOf(context).width);
    final inManual = widget.mode == ChkobbaMode.manuel;
    final tableWidget = ChkobbaTable(
      key: _key('table'),
      cards: slots,
      columns: columns,
      onEmptyTap: inManual ? _board.discardManual : null,
    );
    // Pas de barre de messages sous le tapis : le centre reste fixe quel que soit le mode.
    final Widget centre;
    if (game.winner != null && !over) {
      centre = _FinalCard(state: game);
    } else {
      centre = tableWidget;
    }

    return Stack(
      children: [
        Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 6, 10, 0),
              child: GameHeader(
                unit: 14,
                onMenu: () => Navigator.of(context).maybePop(),
                center: const Expanded(child: SizedBox()),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (game.winner != null)
                      IconButton(
                        tooltip: t('newGame'),
                        onPressed: () => _deal(_board.startNewGame),
                        icon: const Icon(Icons.refresh, color: Colors.white),
                      ),
                    TrophyBadge(
                      target: game.targetScore,
                      size: 44,
                      tint: difficultyTint(widget.difficulty),
                      onTap: () => showGameScores(
                        context,
                        target: game.targetScore,
                        difficulty: widget.difficulty,
                        subtitle: Text(
                          widget.mode == ChkobbaMode.manuel
                              ? 'Mode manuel'
                              : 'Mode automatique',
                        ),
                        rows: [
                          for (final p in Player.values)
                            GameScoreRow(
                              label: _isOnline
                                  ? (p == Player.player
                                      ? _playerName
                                      : _opponentName)
                                  : t(p == Player.player ? 'you' : 'opponent'),
                              value: game.scores[p]!,
                              avatarId: _avatarIds[p.index],
                              rounds: [
                                for (final r in _board.roundHistory)
                                  roundPointsOf(r, p),
                              ],
                            ),
                        ],
                        onStats: () => openGameStats(
                          context,
                          game: 'chkobba',
                          title: 'Chkobba',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: Container(
                key: const ValueKey('chkobba-felt'),
                // Contour extérieur marron BD (#766) : seul le tapis reste vert.
                margin: const EdgeInsets.fromLTRB(4, 6, 4, 6),
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: ComicPalette.tableWood,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: Colors.black, width: 3),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: DecoratedBox(
                    decoration: ScobaPalette.tapisPremiumDecoration,
                    child: Stack(
                      children: [
                        Column(
                          children: [
                            const SizedBox(height: 6),
                            // Rangée de l'adversaire : pile et pioche à gauche, main, avatar à droite (#800).
                            ChkobbaSeatRow(
                              corner: corner,
                              left: const SizedBox.shrink(),
                              hand: KeyedSubtree(
                                key: _key('opp-hand'),
                                child: ChkobbaHand(
                                  cards: game.hands[Player.opponent]!,
                                  arc: true,
                                  mirror: true,
                                  width: cardWidth * 0.8,
                                  height: cardHeight * 0.8,
                                  builder: (card) =>
                                      _opponentCard(card, revealed),
                                ),
                              ),
                              right: _avatarLane(
                                game: game,
                                player: Player.opponent,
                                name: _opponentName,
                                color: ScobaPalette.redText,
                              ),
                            ),
                            // Tapis : toute la hauteur libre entre les deux rangées (#800).
                            Expanded(
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  Padding(
                                    // Bord réservé à la colonne : aucune carte dessous.
                                    padding:
                                        const EdgeInsetsDirectional.fromSTEB(
                                      4,
                                      4,
                                      kChkobbaTrophyRail,
                                      4,
                                    ),
                                    child: Center(child: centre),
                                  ),
                                  ..._tableShowcase(),
                                  // Point d'envol de la donne : toujours présent (#993), l'alerte ne s'affiche qu'à la fin de pioche.
                                  Align(
                                    alignment: Alignment.bottomCenter,
                                    child: Padding(
                                      padding: const EdgeInsets.only(bottom: 4),
                                      child: KeyedSubtree(
                                        key: _key('deck'),
                                        child: game.deck.isEmpty
                                            ? const ChkobbaLastTurnAlert()
                                            : const SizedBox(
                                                width: 90, height: 28),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            // Rangée du joueur : avatar à gauche, main, pile et pioche à droite (#800).
                            ChkobbaSeatRow(
                              corner: corner,
                              left: _avatarLane(
                                game: game,
                                player: Player.player,
                                name: _playerName,
                                color: ScobaPalette.blueText,
                              ),
                              hand: ChkobbaHand(
                                cards: game.hands[Player.player]!,
                                arc: true,
                                width: playerHandHeight * 0.7 * 1.15,
                                height: playerHandHeight * 1.15,
                                builder: (card) =>
                                    _playerHandCard(card, canPlay),
                              ),
                              right: const SizedBox.shrink(),
                            ),
                            const SizedBox(height: 6),
                          ],
                        ),
                        // Médaillons en colonne, côté opposé à l'avatar : la main reste libre.
                        PositionedDirectional(
                          top: cardHeight * 0.8 + 40,
                          end: 4,
                          bottom: 8,
                          child: Align(
                            alignment: AlignmentDirectional.bottomEnd,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: ChkobbaTrophyBoard(
                                // Une carte encore en vol ne compte pas (#354).
                                won: {
                                  for (final p in Player.values)
                                    p: [
                                      for (final c in game.won[p] ?? const [])
                                        if (!_capturing.contains(c.id)) c,
                                    ],
                                },
                                chkobbas: game.chkobbas,
                                visibleByDefault:
                                    widget.difficulty != Difficulty.difficile,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        if (summary != null)
          Positioned.fill(
            child: RoundEndReveal(
              key: ObjectKey(summary),
              burst: _endBurst(summary),
              // En ligne, le tableau arrive avec la dernière carte : on attend son vol.
              hold: Duration(milliseconds: _isOnline ? 1400 : 600),
              onRevealed: _endSeq.boardSettled,
              child: ColoredBox(
                color: Colors.black.withValues(alpha: 0.7),
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: ChkobbaRoundCard(
                      revealed: _endSeq.revealed,
                      summary: summary,
                      avatarIds: _avatarIds,
                      youName: _isOnline ? _playerName : null,
                      oppName: _isOnline ? _opponentName : null,
                      onContinue: () => _deal(_board.continueAfterRound),
                      onReplay: () => _deal(_board.startNewGame),
                      continueLabel: _board.roundContinueLabel,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  /// Annonce de fin de manche (#2249) : qui a marqué le plus sur la manche.
  String _endBurst(ChkobbaRoundScore summary) {
    final winner = summary.state.winner;
    if (winner != null) {
      return winner == Player.player ? t('endWon') : t('endLost');
    }
    int total(Player p) =>
        summary.points[p]!.fold(0, (sum, x) => sum + x.value);
    final diff = total(Player.player) - total(Player.opponent);
    if (diff == 0) return t('endRound');
    return diff > 0 ? t('endWon') : t('endLost');
  }

  /// Largeur d'un coin latéral (#766) : entre 88 et 100 dp selon l'écran.
  static double _cornerWidth(double screenWidth) =>
      math.min(math.max(screenWidth * 0.24, 88.0), 100.0);

  /// Carte de la main du joueur. Appui maintenu : le tapis s'allume sur ses prises (#923).
  /// Tap : la carte est jouée (ou choisie parmi les prises).
  Widget _playerHandCard(ChkobbaCard card, bool canPlay) {
    return MaskedSlot(
      hidden: landing.contains(card.id),
      child: Listener(
        onPointerDown: (_) => _setPreview(canPlay ? card.id : null),
        onPointerUp: (_) => _setPreview(null),
        onPointerCancel: (_) => _setPreview(null),
        child: _liftIfChosen(
          card.id,
          // Hors de mon tour : la main est grisée et opaque (#1872).
          chkobbaHandGrey(
            canPlay: canPlay,
            child: ChkobbaCardFace(
              key: _key('hand:${card.id}'),
              card: card,
              onTap: canPlay ? () => _onPlayerCard(card.id) : null,
              highlight: _isChosen(card.id),
              ringColor: _missedRing(card.id),
            ),
          ),
        ),
      ),
    );
  }

  /// Mode manuel (#1176) : la carte choisie monte un peu au-dessus de la main.
  Widget _liftIfChosen(String id, Widget child) {
    final lifted = _isChosen(id);
    return AnimatedSlide(
      offset: lifted ? const Offset(0, -0.08) : Offset.zero,
      duration: const Duration(milliseconds: 180),
      child: child,
    );
  }

  /// Carte de l'adversaire : dos, sauf celle qu'il montre (#766).
  Widget _opponentCard(ChkobbaCard card, String? revealedId) {
    return MaskedSlot(
      hidden: landing.contains(card.id),
      child: KeyedSubtree(
        key: _key('opp:${card.id}'),
        child: card.id == revealedId
            ? ChkobbaCardFace(card: card, highlight: true)
            : const ChkobbaCardBack(),
      ),
    );
  }

  /// Célébration plein tapis (#1189) : Chkobba ou 7 de carreau, au centre du tapis.
  List<Widget> _tableShowcase() {
    final showcase = _board.showcase;
    // Une instance par événement (clé = compteur) : chaque célébration joue une seule fois,
    // de zéro. Pas de AnimatedSwitcher : son fondu croisé faisait repartir l'animation
    // puis disparaître l'ancienne quand deux célébrations se suivaient.
    return [
      Align(
        child: showcase == null
            ? const SizedBox.shrink(key: ValueKey('showcase-none'))
            : ChkobbaShowcaseOverlay(
                key: ValueKey('showcase-${_board.showcaseSerial}'),
                showcase: showcase,
                trigger: _board.showcaseSerial,
                lifetime: showcase.lifetime,
              ),
      ),
    ];
  }

  /// Carte choisie en mode manuel (#1176).
  bool _isChosen(String id) {
    final manual = widget.mode == ChkobbaMode.manuel;
    return manual && _board.manualCardId == id;
  }

  /// Anneau rouge pendant la séquence d'une prise ratée (#1181).
  Color? _missedRing(String id) {
    if (!_board.missedRingOn) return null;
    if (_board.missedCardId == id) return _missedRed;
    return _board.missedTableIds.contains(id) ? _missedRed : null;
  }

  static const Color _missedRed = Color(0xFFDC2626);

  /// Coin d'avatar (#800) : identité seule, à l'extérieur de la rangée.
  Widget _avatarLane({
    required ChkobbaState game,
    required Player player,
    required String name,
    required Color color,
  }) {
    // Minuteur en ligne : anneau autour de l'avatar du joueur dont c'est le tour.
    final online = widget.online;
    final active = game.winner == null && game.turn == player;
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: _SidePanel(
        key: _key('panel:${player.name}'),
        game: game,
        player: player,
        name: name,
        color: color,
        avatarId: _avatarIds[player.index],
        spinTick: _spinTick[player]!,
        avatarKey: _key('won:${player.name}'),
        countdown: online != null && active ? online.turnSecondsLeft : null,
        countdownMine: online?.isMyTurn ?? false,
      ),
    );
  }

  static int _roundUp(int value, int multiple) =>
      ((value + multiple - 1) ~/ multiple) * multiple;
}
