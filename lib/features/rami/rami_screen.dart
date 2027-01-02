import 'dart:async';
import '../../widgets/round_end_reveal.dart';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart' show RenderStack;
import 'package:flutter/foundation.dart' show ValueListenable, ValueNotifier;

import '../../core/services/feedback_settings.dart';
import '../../core/avatars/avatar_catalog.dart';
import '../../core/avatars/game_avatars.dart';
import '../../core/layout/device_metrics.dart';
import '../../core/audio/sounds.dart';
import '../../core/services/toast.dart';
import '../../game/rami.dart' as rules;
import '../../game/rami_rank.dart';
import '../../core/menu/menu_models.dart';
import 'rami_info.dart';
import 'rami_cancel_orb.dart';
import 'rami_card_view.dart';
import 'rami_card_corner.dart';
import 'rami_discard_shown.dart';
import 'rami_meld_owner_tag.dart';
import 'rami_pose_slot.dart';
import 'rami_direct_plate.dart';
import 'rami_hand_links.dart';
import 'rami_hand_speed_dial.dart';
import 'rami_min_opening_shield.dart';
import 'rami_hand_layout.dart';
import 'rami_hand_rows.dart';
import 'rami_hand_rows_toggle.dart';
import 'rami_hand_spread.dart';
import 'rami_end_title.dart';
import 'rami_round_summary.dart';
import 'rami_score_table.dart';
import 'rami_controller.dart';
import 'rami_reactions.dart';
import '../../widgets/game_reactions.dart';
import 'rami_joker_zones.dart';
import '../../core/strings.dart';
import '../../widgets/game_end_card.dart';
import '../../core/i18n/app_language.dart';
import '../../core/services/ad_free_service.dart';
import '../../core/services/game_end_watcher.dart';
import '../../core/services/interstitial_service.dart';
import '../../core/services/game_end_sequence.dart';
import '../../widgets/exit_guard.dart';
import '../../widgets/game_rays_background.dart';
import '../../widgets/game_scaffold.dart';
import '../../widgets/pulse_glow.dart';
import '../../core/services/saved_game_store.dart';
import '../../core/services/profile_store.dart';
import '../../widgets/resume_game.dart';
import '../../core/theme/comic_palette.dart';
import '../../widgets/dialog_button.dart';
import '../../widgets/result_dialog.dart';
import '../../widgets/round_result_panel.dart';
import '../../widgets/trophy_badge.dart';
import '../../widgets/card_motion.dart';
import '../../widgets/difficulty_chip.dart';
import '../../widgets/game_header.dart';
import 'rami_scores_overlay.dart';
import 'rami_seat_badge.dart';
import 'rami_seat_info.dart';
import '../../game/table_seats.dart';
import '../../core/stats/game_result_mapping.dart';

part 'rami_parts/rami_constants.dart';
part 'rami_parts/rami_gestures.dart';
part 'rami_parts/rami_widgets.dart';

/// Écran du Rami. Logique dans RamiController et lib/game/rami.dart.
class RamiScreen extends StatefulWidget {
  const RamiScreen({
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
  State<RamiScreen> createState() => _RamiScreenState();
}

class _RamiScreenState extends State<RamiScreen>
    with CardMotionMixin<RamiScreen> {
  TableSeats get _table => widget.seats;

  /// Siège du joueur local.
  int get _me => _table.local;

  late final RamiController _c = RamiController(
    // Seule la partie solo est sauvegardée sur l'appareil.
    store: _table.isSolo ? const SharedPreferencesSavedGameStore() : null,
    seats: _table,
    targetScore: widget.targetScore,
    difficulty: aiLevelFor(rules.AiLevel.values, widget.difficulty),
    onMessage: _showMessage,
  );

  /// Clés des zones cibles (« discard », « table », « meld:id », « hand:id »), pour le test de position.
  final Map<String, GlobalKey> _keys = {};
  final GlobalKey _bodyKey = GlobalKey();
  _Press? _press;
  // Anneau de menu ouvert par un tap sur mon avatar (#2018) : son centre.
  // Glisser en cours : notifié seulement si la carte ou la cible change (#1622).
  // La position est séparée, lue par l'overlay seul.
  final ValueNotifier<_Drag?> _dragNotifier = ValueNotifier<_Drag?>(null);
  final ValueNotifier<Offset> _dragPointer = ValueNotifier<Offset>(Offset.zero);
  _Drag? get _drag => _dragNotifier.value;
  // Largeur réelle des cartes de la main (la carte glissée garde cette taille).
  double _handCardWidth = 0;

  /// Cartes de la rangée du fond (#2209), vide quand la main tient sur une rangée.
  Set<String> _handBackRow = const {};

  /// Choix du joueur : grande main sur deux rangées (#2211).
  bool _twoRows = true;
  // Pseudo du joueur local : tiré du profil local, « Toi » par défaut (#838).
  String _myName = 'Toi';

  // Avatars des 4 sièges, rangés par siège (issue #552).
  late List<String> _avatarIds =
      _table.bySeat([defaultAvatar.id, ...tableAiAvatarIds]);
  final ValueListenable<bool> _adFree = AdFreeService.instance.active;
  final GameEndSequence _endSeq = GameEndSequence();
  late final GameEndWatcher _endWatcher = GameEndWatcher(
    isEnded: () => _c.game.matchWinner != null,
    onEnded: () {
      recordGameEnd(ramiRecord(
        matchWinner: _c.game.matchWinner,
        scores: _c.game.scores,
        me: _me,
        difficulty: widget.difficulty.name,
        at: DateTime.now(),
      ));
      _endSeq.arm(InterstitialService.instance.onGameFinished);
    },
  );

  final GameReactions _reactions = GameReactions();

  @override
  void initState() {
    super.initState();
    setRamiSeatNames(_avatarIds, _me);
    _reactions.watch(_c, () => _c.game, ramiReactions);
    InterstitialService.instance.preload();
    loadRamiTwoRows().then((value) {
      if (mounted) setState(() => _twoRows = value);
    });
    // Faces et dos en cache avant le premier coup adverse (#1056).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        precacheRamiCards(
          context,
          _handCardWidthFor(MediaQuery.sizeOf(context)),
        );
      }
    });
    loadGameAvatars(seats: 4).then((ids) {
      if (mounted) {
        final bySeat = _table.bySeat(ids);
        setRamiSeatNames(bySeat, _me);
        setState(() => _avatarIds = bySeat);
      }
    });
    loadProfile().then((profile) {
      if (mounted && profile.name.trim().isNotEmpty) {
        setState(() => _myName = profile.name.trim());
      }
    });
    _c.addListener(_endWatcher.check);
    _c.addListener(_onRamiChanged);
    _c.restore().then((_) {
      _ready = true;
      _snapshot();
      // Partie neuve : la première donne est animée.
      if (!_restored) _distribute();
      if (mounted) offerResume(context, _c);
    });
    _adFree.addListener(_onAdFreeChanged);
  }

  @override
  void dispose() {
    _reactions.dispose();
    Sounds.cancelDeal();
    _endSeq.dispose();
    _adFree.removeListener(_onAdFreeChanged);
    _c.removeListener(_endWatcher.check);
    _c.removeListener(_onRamiChanged);
    _c.dispose();
    _dragNotifier.dispose();
    _dragPointer.dispose();
    super.dispose();
  }

  void _onAdFreeChanged() {
    if (mounted) setState(() {});
  }

  void _showMessage(String message) {
    if (!mounted) return;
    // Tous les messages du contrôleur sont des actions refusées.
    showToast(context, message, type: ToastType.error);
  }

  GlobalKey _key(String name) => _keys.putIfAbsent(name, () => GlobalKey());

  /// Nom affiché d'un siège : mon pseudo pour moi, sinon le prénom du siège (#838).
  String _nameOf(int seat) => seat == _me ? _myName : _seatNames[seat];

  // -------------------------------------------------------------------------
  // Glisser-déposer : positions calculées à partir des clés
  // -------------------------------------------------------------------------

  Rect? _rectOf(GlobalKey key) {
    final box = key.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return null;
    // Les cartes de la main sont inclinées : seul le coin haut-gauche ne suffit pas (#1408).
    final size = box.size;
    final corners = [
      Offset.zero,
      Offset(size.width, 0),
      Offset(0, size.height),
      Offset(size.width, size.height),
    ];
    return ramiBoundingRect(corners.map((p) => box.localToGlobal(p)));
  }

  RamiDropTarget? _targetAt(Offset point, {String? dragId}) {
    RamiDropTarget? table;
    RamiDropHand? handHit;
    var handIndex = -1;
    var inHandRow = false;
    for (final entry in _keys.entries) {
      // Cases des cartes du tapis : servent seulement aux vols, pas à la pose (#1056).
      if (entry.key.startsWith('slot:')) continue;
      // La carte glissée reste à sa place : elle ne doit pas se viser elle-même (#1170).
      if (dragId != null && entry.key == 'hand:$dragId') continue;
      final rect = _rectOf(entry.value);
      if (rect == null || !rect.contains(point)) continue;
      final name = entry.key;
      if (name == 'handrow') {
        inHandRow = true;
      } else if (name == 'table') {
        table = const RamiDropTable();
      } else if (name == 'discard') {
        return const RamiDropDiscard();
      } else if (name.startsWith('meld:')) {
        return RamiDropMeld(
          name.substring(5),
          right: point.dx > rect.center.dx,
        );
      } else if (name.startsWith('hand:')) {
        // Cartes qui se chevauchent : la carte affichée au-dessus (dessinée en dernier) gagne (#1248).
        final id = name.substring(5);
        final index = _c.displayed.indexWhere((card) => card.id == id);
        if (index > handIndex) {
          handIndex = index;
          handHit = RamiDropHand(id, after: point.dx > rect.center.dx);
        }
      }
    }
    if (handHit != null) return handHit;
    if (inHandRow) {
      final hand = _rowAt(point, _handTargetRects(dragId));
      if (hand.isNotEmpty) {
        // Au bord gauche : avant la première carte ; au bord droit : après la dernière (#1250).
        if (point.dx < hand.first.rect.left) {
          return RamiDropHand(hand.first.id, after: false);
        }
        if (point.dx > hand.last.rect.right) {
          return RamiDropHand(hand.last.id, after: true);
        }
        // Entre deux cartes : la cible reste celle d'avant si elle existe encore (#1170).
        final previous = _drag?.target;
        if (previous is RamiDropHand &&
            hand.any((entry) => entry.id == previous.id)) {
          return previous;
        }
        // Sinon, la carte dont le centre est le plus proche du point.
        var best = hand.first;
        for (final entry in hand) {
          if ((point.dx - entry.rect.center.dx).abs() <
              (point.dx - best.rect.center.dx).abs()) {
            best = entry;
          }
        }
        return RamiDropHand(best.id, after: point.dx > best.rect.center.dx);
      }
    }
    return table;
  }

  /// Sur deux rangées (#2209), seules les cartes de la rangée sous le doigt comptent.
  List<({String id, Rect rect})> _rowAt(
    Offset point,
    List<({String id, Rect rect})> hand,
  ) {
    final front = [
      for (final e in hand)
        if (!_handBackRow.contains(e.id)) e,
    ];
    if (front.isEmpty || front.length == hand.length) return hand;
    final edge = front.map((e) => e.rect.top).reduce(math.min);
    if (point.dy >= edge) return front;
    return [
      for (final e in hand)
        if (_handBackRow.contains(e.id)) e,
    ];
  }

  /// Cartes de la main (sauf la carte glissée) avec leur rectangle à l'écran, dans l'ordre de la main.
  List<({String id, Rect rect})> _handTargetRects(String? dragId) {
    final result = <({String id, Rect rect})>[];
    for (final card in _c.displayed) {
      if (card.id == dragId) continue;
      final key = _keys['hand:${card.id}'];
      if (key == null) continue;
      final rect = _rectOf(key);
      if (rect != null) result.add((id: card.id, rect: rect));
    }
    return result;
  }

  Offset _toLocal(Offset global) {
    final box = _bodyKey.currentContext?.findRenderObject();
    return box is RenderBox ? box.globalToLocal(global) : global;
  }

  /// Met à jour le glisser. Un déplacement ne reconstruit que l'overlay (#1622).
  void _setDrag(_Drag? next) {
    final current = _dragNotifier.value;
    if (next == null) {
      if (current != null) _dragNotifier.value = null;
      return;
    }
    _dragPointer.value = next.local;
    if (current != null &&
        current.id == next.id &&
        identical(current.card, next.card) &&
        current.target == next.target) {
      return;
    }
    _dragNotifier.value = next;
  }

  void _onPointerDown(
    PointerDownEvent event,
    String id, {
    String? fromMeld,
    rules.RamiCard? card,
  }) {
    _closeScores();
    // Un appui précédent resté sans relâchement (tap sur un paquet posé) ne doit pas
    // garder la carte du paquet : chaque nouvel appui remplace l'ancien (fantôme dans la main).
    _press?.holdTimer?.cancel();
    final press = _Press(id, event.position, fromMeld: fromMeld, card: card);
    _press = press;
    _setDrag(null);
    // Appui maintenu : seulement pour les cartes de la main, sans glisser.
    if (fromMeld == null) {
      press.holdTimer = Timer(ramiHoldDelay, () {
        if (_press != press || press.active) return;
        press.held = true;
        selectionHaptic();
        // Sélection à l'appui long : une carte déjà sélectionnée le reste.
        _c.selectHeld(id);
        press.keepSelected = {..._c.selected}..remove(id);
        press.lastGlided = id;
      });
    }
  }

  /// Annule le délai d'appui maintenu pour l'appui [press].
  void _cancelHold(_Press? press) {
    press?.holdTimer?.cancel();
  }

  void _onPointerMove(PointerMoveEvent event) {
    final press = _press;
    if (press == null) return;
    // Appui maintenu : le doigt sélectionne les cartes survolées, sans glisser.
    if (press.held) {
      _glideHeld(press, event.position);
      return;
    }
    // Combinaison valide sélectionnée : pas de glisser, seul le tap sur la couche pose (#1322).
    if (_c.canPoseSelection && !press.active) return;
    // Carte d'un paquet hors de son tour : rien ne peut être joué, pas de glisser (#1395).
    if (press.fromMeld != null && !_c.canPlay) return;
    if (!press.active) {
      if ((event.position - press.start).distance < _dragThreshold) return;
      press.active = true;
      // Un glisser annule l'appui maintenu : la carte suit le doigt.
      _cancelHold(press);
    }
    _setDrag(
      _Drag(
        press.id,
        _toLocal(event.position),
        _previewAt(event.position, press),
        card: press.card,
      ),
    );
  }

  /// Carte de la main sous [point] (la plus haute si elles se chevauchent), ou null.
  String? _handCardIdAt(Offset point) {
    String? best;
    var bestIndex = -1;
    for (final entry in _keys.entries) {
      if (!entry.key.startsWith('hand:')) continue;
      final rect = _rectOf(entry.value);
      if (rect == null || !rect.contains(point)) continue;
      final id = entry.key.substring(5);
      final index = _c.displayed.indexWhere((card) => card.id == id);
      if (index > bestIndex) {
        bestIndex = index;
        best = id;
      }
    }
    return best;
  }

  /// Appui maintenu puis glisser : la carte survolée se sélectionne, la précédente de ce geste
  /// se désélectionne.
  void _glideHeld(_Press press, Offset point) {
    final id = _handCardIdAt(point);
    if (id == null) return;
    _c.glideSelect(id, leaving: press.lastGlided, keep: press.keepSelected);
    press.lastGlided = id;
  }

  /// Cible montrée pendant le glisser. Pour une carte prise dans un paquet, seule une cible
  /// que le moteur accepte est montrée : sinon l'écart et le fantôme mentent (#1395).
  RamiDropTarget? _previewAt(Offset point, _Press press) {
    final target = _targetAt(point, dragId: press.id);
    final from = press.fromMeld;
    if (from == null) return target;
    return _c.canMoveFromMeld(press.id, from, target) ? target : null;
  }

  void _onPointerUp(PointerUpEvent event) {
    final press = _press;
    _press = null;
    _setDrag(null);
    // À lire avant d'annuler l'appui maintenu, qui remet `held` à faux.
    final wasHeld = press?.held ?? false;
    _cancelHold(press);
    if (press == null) return;
    final from = press.fromMeld;
    if (press.active) {
      // Glisser-déposer : pas d'animation de vol (#944).
      _silentDrop = true;
      try {
        if (from != null) {
          _c.moveFromMeld(
            press.id,
            from,
            _targetAt(event.position, dragId: press.id),
          );
        } else {
          _c.dropCard(press.id, _targetAt(event.position, dragId: press.id));
        }
      } finally {
        _silentDrop = false;
      }
    } else if (from == null && !wasHeld) {
      // Après un appui maintenu, la carte est déjà sélectionnée : pas de tap.
      _c.tap(press.id);
    }
  }

  /// Vrai pendant un glisser-déposer : le départ de la carte n'est pas animé (#944).
  bool _silentDrop = false;

  void _onPointerCancel() {
    _cancelHold(_press);
    _press = null;
    _setDrag(null);
  }

  // -------------------------------------------------------------------------
  // Construction
  // -------------------------------------------------------------------------

  /// Mise en page en LTR, même en arabe : les boutons gardent leur place (#241).
  @override
  Widget build(BuildContext context) => Directionality(
        textDirection: TextDirection.ltr,
        child: _buildScreen(context),
      );

  /// Largeur d'une carte de la main, en dp : même calcul pour l'écran et le précache (#1625).
  /// Cartes agrandies sur l'écran Rami (la formule de DeviceMetrics reste celle du source).
  double _handCardWidthFor(Size size) {
    final metrics = DeviceMetrics(width: size.width, height: size.height);
    return metrics.ramiHandCardWidth * _ramiCardScale;
  }

  Widget _buildScreen(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final handWidth = _handCardWidthFor(size);

    return ExitGuard(
      child: ListenableBuilder(
        listenable: _c,
        builder: (context, _) {
          final g = _c.game;
          return ReactionScope(
            reactions: _reactions,
            child: GameScaffold(
              showAd: !_adFree.value,
              // Fond rayons propre au Rami (#809).
              background: const GameRaysBackground(gameName: 'Rami'),
              overlays: [
                if (g.phase == rules.RamiPhase.end && g.roundResult != null)
                  Positioned.fill(
                    child: RoundEndReveal(
                      key: ValueKey('end-${g.round}'),
                      burst: _revealBurst(g),
                      onRevealed: _endSeq.boardSettled,
                      child: _summary(g),
                    ),
                  ),
              ],
              child: Stack(
                key: _bodyKey,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                    child: Column(
                      children: [
                        _header(g),
                        const SizedBox(height: 6),
                        Expanded(
                          child: ValueListenableBuilder<_Drag?>(
                            valueListenable: _dragNotifier,
                            builder: (context, _, __) {
                              return _tableWithScores(handWidth, g);
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                  _dragOverlay(handWidth),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _header(rules.RamiState g) {
    return GameHeader(
      onMenu: () => Navigator.of(context).maybePop(),
      center: Expanded(
        // Même hauteur que la coupe : les infos ne prennent rien au tapis.
        child: SizedBox(
          height: 48,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  tf('round', {'n': '${g.round}'}),
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                RamiInfoPlates(game: g, me: _me, nameOf: _nameOf),
              ],
            ),
          ),
        ),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Bouclier du seuil d'ouverture à la place du livre de règles (#1169).
          RamiMinOpeningShield(
            key: _key('shield'),
            minimum: rules.minOpening(g),
            label: tf('ramiMinOpen', {'n': '${rules.minOpening(g)}'}),
          ),
          // Petit espace entre le bouclier et la coupe (#1184).
          const SizedBox(width: RamiMinOpeningShield.trailingGap),
          Semantics(
            label: tf('target', {'n': '${g.targetScore}'}),
            child: SizedBox(
              width: 48,
              height: 48,
              child: Center(
                child: TrophyBadge(
                  target: g.targetScore,
                  tint: difficultyTint(widget.difficulty),
                  // La coupe ouvre le panneau des scores (#1084).
                  onTap: () => setState(() => _scoresOpen = true),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Scores cachés par défaut : un onglet en haut du tapis ouvre le panneau superposé (#528).
  /// Le tapis garde toute sa taille quand le panneau est ouvert.
  bool _scoresOpen = false;

  /// Position de chaque avatar adverse sur son bord, modifiable en glissant (-1 à 1).
  final Map<int, double> _seatEdge = {...ramiSeatEdgeDefault};

  /// Glisse l'avatar d'un adversaire le long de son bord, mesuré sur la taille du tapis.
  /// [seat] est ici la position à l'écran (1 à 3).
  void _dragSeat(int seat, Offset delta, BuildContext ctx) {
    final stack = ctx.findAncestorRenderObjectOfType<RenderStack>();
    if (stack == null) return;
    final cur = _seatEdge[seat]!;
    setState(() {
      _seatEdge[seat] = ramiSeatEdgeMove(seat, cur, delta, stack.size);
    });
  }

  Widget _tableWithScores(double handWidth, rules.RamiState g) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(child: _tableSection(handWidth, g)),
        // Jauge posée sur le cadre du tapis : aucune place prise.
        Positioned.fill(child: RamiFrameGauge(game: g, me: _me)),
        // Badges des adversaires sur le bord du tapis, sens horaire (#589).
        for (final (position, seat) in [
          for (var p = 1; p < _table.count; p++) (p, _table.seatAt(p)),
        ])
          Align(
            alignment: ramiSeatEdgeAlignment(position, _seatEdge[position]!),
            child: Padding(
              padding: EdgeInsets.only(
                left: position == 1 ? 4 : 0,
                top: position == 2 ? 4 : 0,
                right: position == 3 ? 4 : 0,
              ),
              // Glisser le long du bord : vertical à gauche et à droite, horizontal en haut.
              child: Builder(
                builder: (ctx) => GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onPanUpdate: (d) => _dragSeat(position, d.delta, ctx),
                  child: ReactionAnchor(
                    seat: seat,
                    onLeft: position == 3,
                    child: RamiSeatBadge(
                      key: _key('dest:$seat'),
                      name: _nameOf(seat),
                      cards: g.hands[seat].length,
                      avatarId: _avatarIds[seat],
                      avatarState: _avatarStateOf(seat, g),
                      quarterTurns: ramiSeatQuarterTurns(position),
                      active: g.turn == seat && g.phase != rules.RamiPhase.end,
                      onTap: () => _showSeatInfo(seat),
                    ),
                  ),
                ),
              ),
            ),
          ),
        // Voile qui s'estompe avec le panneau (#591) ; toucher le tapis hors du
        // panneau le referme (sans jouer le coup).
        Positioned.fill(
          child: RamiScoresScrim(
            key: _key('scrim'),
            open: _scoresOpen,
            onTap: _closeScores,
          ),
        ),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: RamiScoresPanel(
            open: _scoresOpen,
            onClose: _closeScores,
            // Le panneau sort du tapis : même vert et même cadre (#838).
            feltColor: _feltColor,
            frameColor: _frameColor,
            difficulty: widget.difficulty,
            child: _scores(g),
          ),
        ),
        // Toggle 1 / 2 rangées (#2211), bas-gauche du tapis, pour une grande main.
        if (_c.displayed.length > ramiHandSingleRowMax)
          Positioned(
            left: RamiHandSpeedDial.margin,
            bottom: RamiHandSpeedDial.margin,
            child: RamiHandRowsToggle(
              twoRows: _twoRows,
              onTap: _toggleRows,
            ),
          ),
        // Menu d'actions de la main (#2070) : petit bouton bas-droit du tapis.
        Positioned.fill(
          child: RamiHandSpeedDial(
            tooltip: Strings.ramiMenuActions,
            onSort: _c.sortNext,
            onLink: _c.linkSelected,
            onUnlink: _c.unlinkSelected,
            sortLabel: Strings.ramiMenuSort,
            linkLabel: Strings.ramiMenuLink,
            unlinkLabel: Strings.ramiMenuUnlink,
            canLink: _c.canLinkSelected,
            canUnlink: _c.canUnlinkSelected,
          ),
        ),
      ],
    );
  }

  /// La main est affichée sur deux rangées (#2211).
  bool get _handOnTwoRows =>
      _twoRows && _c.displayed.length > ramiHandSingleRowMax;

  void _toggleRows() {
    setState(() => _twoRows = !_twoRows);
    saveRamiTwoRows(_twoRows);
  }

  /// Ferme le panneau dès que le joueur agit (carte, pioche, nouvelle manche) (#528).
  void _closeScores() {
    if (_scoresOpen) setState(() => _scoresOpen = false);
  }

  /// Case d'un siège pour les vols : son badge sur le bord du tapis (#532).
  Rect? _seatRect(int seat) {
    return _rectOf(_key('dest:$seat'));
  }

  /// État de l'avatar d'un siège (issue #552) : neutre pendant la manche,
  /// heureux pour le gagnant et fâché pour les autres en fin de manche.
  AvatarState _avatarStateOf(int seat, rules.RamiState g) {
    final winner = g.roundResult?.winner;
    final winners = winner == null ? <int>[] : <int>[winner];
    return gameAvatarState(
      seat: seat,
      finished: g.phase == rules.RamiPhase.end,
      winners: winners,
    );
  }

  /// Score d'un siège, avec son avatar (issue #552).
  /// Popup d'un siège : pseudo, score et cartes en main (#887).
  void _showSeatInfo(int seat) {
    final g = _c.game;
    unawaited(
      RamiSeatInfo.show(
        context,
        name: _nameOf(seat),
        score: g.scores[seat],
        cards: g.hands[seat].length,
        avatarId: _avatarIds[seat],
        avatarState: _avatarStateOf(seat, g),
      ),
    );
  }

  /// Panneau des scores Rami (#2219) : tableau une colonne par joueur, une ligne par manche.
  Widget _scores(rules.RamiState g) {
    final columns = [
      for (final seat in _table.fromLocal)
        RamiScoreColumn(
          label: _nameOf(seat),
          total: g.scores[seat],
          avatarId: _avatarIds[seat],
          rounds: [for (final r in g.roundHistory) r[seat]],
          leader: _ramiLeader(g, seat),
        ),
    ];
    return KeyedSubtree(
      key: _key('scores-table'),
      child: RamiScoreTable(
        columns: columns,
        onTapColumn: (column) => _showSeatInfo(_table.seatAt(column)),
        maxBodyHeight: MediaQuery.sizeOf(context).height * 0.45,
      ),
    );
  }

  /// Au Rami le total le plus bas gagne : seul joueur en tête, sa puce passe en or.
  bool _ramiLeader(rules.RamiState g, int seat) {
    final lowest = g.scores.reduce((a, b) => a < b ? a : b);
    return g.scores[seat] == lowest &&
        g.scores.where((x) => x == lowest).length == 1;
  }

  /// Plaque RAMI DIRECTE : seulement en posant sous la mise min (#1671).
  bool _directVisible(rules.RamiState g) => RamiDirectPlate.visible(
        myTurn: g.turn == _me,
        hasLayOff: g.layOffs.isNotEmpty,
        opened: g.opened[_me],
        stagedPoints: _c.stagedPoints,
        openMinimum: _c.openMinimum,
      );

  Widget _tableSection(double handWidth, rules.RamiState g) {
    return Container(
      // Deux rangées : pas de marge sous la main (#2211).
      padding: EdgeInsets.fromLTRB(8, 8, 8, _handOnTwoRows ? 0 : 8),
      decoration: BoxDecoration(
        color: _feltColor,
        borderRadius: BorderRadius.circular(22),
        // Pas de contour doré sur le tapis quand c'est mon tour (#952) :
        // l'indication du tour reste sur l'avatar de mon siège.
        border: Border.all(
          color: _frameColor,
          width: 6,
        ),
        boxShadow: const [
          BoxShadow(color: _frameColor, spreadRadius: 3, offset: Offset(0, 8)),
        ],
      ),
      child: Column(
        children: [
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final sizes = [
                  for (final meld in g.table) meld.cards.length,
                ];
                final pileWidth = ramiPileWidth(handWidth);
                // Pioche et défausse posées sur le tapis, en bas à droite (#1236).
                final pile = RamiPileFootprint(
                  width: pileWidth,
                  height: ramiPileStackHeight(pileWidth),
                );
                final areaWidth = constraints.maxWidth - 16;
                final areaHeight = constraints.maxHeight - 12;
                // Zoom adaptatif : les cartes du tapis rétrécissent pour que tous les paquets tiennent.
                final meldWidth = ramiTableCardWidth(
                  sizes,
                  areaWidth,
                  areaHeight,
                  handWidth * 0.8,
                  pile: pile,
                );
                return Stack(
                  fit: StackFit.expand,
                  clipBehavior: Clip.none,
                  children: [
                    Positioned.fill(
                      child: _tableCards(
                        meldWidth,
                        areaWidth,
                        areaHeight,
                        pile,
                        g,
                      ),
                    ),
                    // Sélection valide : couche semi-transparente sur tout le tapis (#1322, #1373).
                    if (_c.canPoseSelection)
                      Positioned.fill(
                        child: RamiPoseOverlay(
                          key: _key('pose-slot'),
                          // Pleine largeur et pleine hauteur du tapis : du début à la fin (#1373).
                          width: constraints.maxWidth,
                          height: constraints.maxHeight,
                          onTap: _c.pose,
                        ),
                      ),
                    Positioned(
                      right: 6,
                      bottom: 6,
                      // Pioche et défausse descendues (#1314) : plus loin du joueur de droite.
                      child: Transform.translate(
                        offset: ramiPileOffset(),
                        child: _piles(pileWidth, g),
                      ),
                    ),
                    // Rami directe : plaque à cheval sur le cadre, au-dessus des cartes.
                    if (_directVisible(g))
                      const Positioned(
                        left: 0,
                        top: -14,
                        child: RamiDirectPlate(),
                      ),
                  ],
                );
              },
            ),
          ),
          // Ma main est posée dans le même tapis : un seul grand tapis (#838).
          // Débordement sous la bordure du tapis (#1076) : visuel seulement, la mise en page ne bouge pas.
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Transform.translate(
              offset: ramiHandOffset(),
              child: _handRow(handWidth),
            ),
          ),
          // Mon avatar sous mes cartes, au milieu (#1166) : libère le coin bas-gauche du tapis.
          // Hauteur fixe (#1541) : l'avatar qui grandit à mon tour ne repousse pas la main.
          SizedBox(
            height: ramiMySeatSlotHeight,
            child: Center(
              child: Transform.translate(
                offset: ramiMySeatOffset(),
                child: ReactionAnchor(
                  seat: _me,
                  child: RamiSeatBadge(
                    key: _key('dest:$_me'),
                    name: _nameOf(_me),
                    cards: g.hands[_me].length,
                    avatarId: _avatarIds[_me],
                    avatarState: _avatarStateOf(_me, g),
                    active: _c.myTurn,
                    replacement: _avatarCancelOrb() ?? _avatarReturnOrb(),
                    pointsChip: _stagedPointsChip(),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Chip « valeur / minimum » des paquets posés, sous mon avatar (#1620).
  Widget? _stagedPointsChip() {
    final c = _c;
    if (!c.showStagedPoints) return null;
    final reached = c.stagedPoints >= c.openMinimum;
    return Semantics(
      label: 'Paquets posés : ${c.stagedPoints} sur ${c.openMinimum} points',
      child: ExcludeSemantics(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
          decoration: BoxDecoration(
            color: reached ? ComicPalette.seatGreen : ComicPalette.paper,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: ComicPalette.ink, width: 1.5),
          ),
          child: Text(
            '${c.stagedPoints} / ${c.openMinimum}',
            style: TextStyle(
              color: reached ? ComicPalette.white : ComicPalette.ink,
              fontSize: 10,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ),
    );
  }

  /// Remettre la carte prise (#1619) : remplace mon avatar, à sa place exacte, quand une carte prise est à reprendre.
  Widget? _avatarReturnOrb() {
    final c = _c;
    if (!c.canReturnTaken) return null;
    // Bouton rouge 3D à flèche grasse, à la taille de mon avatar actif.
    return RamiCancelOrb(
      label: Strings.actReturnTaken,
      icon: Icons.undo,
      onTap: c.returnTaken,
      size: ramiMySeatActiveAvatarSize,
    );
  }

  /// Annuler pendant la pose (#1656) : mon avatar devient lui-même un bouton rouge 3D pulsant.
  Widget? _avatarCancelOrb() {
    final c = _c;
    if (!c.canCancel) return null;
    return RamiCancelOrb(
      label: Strings.actCancel,
      onTap: c.cancel,
      size: ramiMySeatActiveAvatarSize,
    );
  }

  /// Pioche : la carte-dos vole vers le bas de l'écran si les animations sont activées (#224).
  // -------------------------------------------------------------------------
  // Mouvements animés (#238) : distribution et cartes qui quittent la main.
  // Une seule règle pour tous les passages : la carte vole vers sa destination.
  // -------------------------------------------------------------------------

  static const _flightStagger = Duration(milliseconds: 40);
  bool _ready = false;
  bool _restored = false;
  bool _dealPending = false;
  List<rules.RamiCard> _lastHand = const [];
  rules.RamiState? _lastGame;

  void _snapshot() {
    _lastHand = List.of(_c.hand);
    _lastGame = _c.game;
  }

  /// Lance une action qui donne une nouvelle manche : la distribution est animée.
  void _deal(VoidCallback action) {
    _closeScores();
    _dealPending = true;
    action();
    _dealPending = false;
  }

  void _onRamiChanged() {
    final prevHand = _lastHand;
    final prevGame = _lastGame;
    final g = _c.game;
    if (identical(g, prevGame)) return;
    if (!_ready) {
      _restored = true;
      return;
    }
    _snapshot();
    final still = {for (final card in _c.hand) card.id};
    final leaving = [
      for (final card in prevHand)
        if (!still.contains(card.id)) card,
    ];
    if (ramiShouldFlyLeaving(
      silentDrop: _silentDrop,
      hasLeaving: leaving.isNotEmpty,
    )) {
      _flyLeaving(leaving);
    }
    if (_dealPending) {
      _distribute();
    } else if (prevGame != null) {
      _flyAiMoves(prevGame, g);
    }
  }

  /// Coups des adversaires (#316) : pioche et défausse volent depuis / vers leur place.
  void _flyAiMoves(rules.RamiState prev, rules.RamiState next) {
    final seat = prev.turn;
    final chip = _seatRect(seat);
    final pile = _rectOf(_key('discard'));
    if (chip == null || pile == null) return;
    final flights = <CardFlight>[];
    final moves = ramiAiMoves(prev, next, _me);
    // Recyclage (#646) : la pioche part seulement quand la défausse est revenue en pioche.
    final recycleCount = moves.contains(RamiAiMove.recycle)
        ? ramiRecycleFlightCount(prev.discard.length)
        : 0;
    final drawDelay = ramiRecycleTotal(recycleCount);
    for (final move in moves) {
      switch (move) {
        case RamiAiMove.recycle:
          for (var i = 0; i < recycleCount; i++) {
            flights.add(_recycleFlight(pile, next.stock, i));
          }
        case RamiAiMove.drawStock:
          final stock = _rectOf(_key('stock'));
          if (stock == null) break;
          flights.add(CardFlight(
            from: stock,
            to: () => _seatTarget(seat, stock),
            child: RamiBackView(
              width: stock.width,
              asset: ramiStockBackAsset(prev.stock),
            ),
            delay: drawDelay,
            duration: ramiAiFlightDuration,
            curve: Curves.easeOutCubic,
          ));
        case RamiAiMove.takeDiscard:
          if (prev.discard.isEmpty) break;
          final top = prev.discard.last;
          flights.add(CardFlight(
            from: pile,
            to: () => _seatTarget(seat, pile),
            child: RamiCardView(card: top, width: pile.width),
            duration: ramiAiFlightDuration,
            curve: Curves.easeOutCubic,
          ));
        case RamiAiMove.discard:
          final card = next.discard.last;
          final from = Rect.fromCenter(
            center: chip.center,
            width: pile.width,
            height: pile.height,
          );
          flights.add(CardFlight(
            from: from,
            to: () => _rectOf(_key('discard')),
            child: RamiCardView(card: card, width: pile.width),
            duration: ramiAiFlightDuration,
            landingId: card.id,
            curve: Curves.easeOutCubic,
          ));
      }
    }
    // Paquets posés par l'adversaire (#878) : un paquet après l'autre (#943), carte par carte.
    final packs = ramiNewTablePacks(prev, next, _me);
    final delays = ramiPackDelays(
      [for (final pack in packs) pack.length],
      flight: ramiAiFlightDuration,
    );
    var posed = 0;
    for (final pack in packs) {
      for (final card in pack) {
        final from = Rect.fromCenter(
          center: chip.center,
          width: pile.width,
          height: pile.height,
        );
        flights.add(CardFlight(
          from: from,
          to: () => _targetFor(card.id, from),
          child: RamiCardView(card: card, width: pile.width),
          delay: delays[posed++],
          duration: ramiAiFlightDuration,
          landingId: card.id,
          curve: Curves.easeOutCubic,
        ));
      }
    }
    if (flights.isEmpty) return;
    // L'IA ne joue son coup suivant qu'une fois ces vols finis (#1586).
    _c.beginAnimation();
    flyAfterRender(flights, onSettled: _c.endAnimation);
  }

  /// Vol des cartes qui quittent la main vers leur destination (défausse, combinaison, tapis).
  /// Un paquet posé part après le précédent, carte par carte (#592, #943).
  void _flyLeaving(List<rules.RamiCard> leaving) {
    final flights = <CardFlight>[];
    final packs = ramiPacksAmong(
      _c.game,
      {for (final card in leaving) card.id},
    );
    final packSizes = [for (final pack in packs) pack.length];
    final delays = ramiPackDelays(packSizes);
    // Le jet à la défausse (#1434) attend que le dernier paquet soit entièrement déposé.
    final afterPacks = ramiPacksEndDelay(packSizes);
    final delayOf = <String, Duration>{};
    var posed = 0;
    for (final pack in packs) {
      for (final card in pack) {
        delayOf[card.id] = delays[posed++];
      }
    }
    var loose = 0;
    for (final card in leaving) {
      final from = _rectOf(_key('hand:${card.id}'));
      if (from == null) continue;
      final posedDelay = delayOf[card.id];
      flights.add(
        CardFlight(
          from: from,
          to: () => _targetFor(card.id, from),
          child: RamiCardView(card: card, width: from.width),
          delay: posedDelay ?? afterPacks + _flightStagger * loose++,
          landingId: card.id,
        ),
      );
    }
    // Destinations lues après le rendu : la nouvelle position existe alors.
    flyAfterRender(flights);
  }

  Rect? _targetFor(String id, Rect from) {
    final g = _c.game;
    if (_c.top?.id == id) return _rectOf(_key('discard'));
    for (final meld in g.table) {
      final index = meld.cards.indexWhere((card) => card.id == id);
      if (index >= 0) {
        // Case réelle de la carte : sa taille est celle du tapis, pas celle de la pioche (#1056).
        final slot = _rectOf(_key('slot:$id'));
        if (slot != null) return slot;
        final r = _rectOf(_key('meld:${meld.id}'));
        if (r == null) return null;
        // Chaque carte vise sa place dans le paquet, pas le paquet entier (#592).
        return Rect.fromLTWH(
          ramiMeldSlotLeft(r.left, from.width, index),
          r.top,
          from.width,
          from.height,
        );
      }
    }
    return null;
  }

  /// Place d'un adversaire pour un dos de carte (centre de son bloc, taille de la carte).
  Rect? _seatTarget(int seat, Rect from) {
    final chip = _seatRect(seat);
    if (chip == null) return null;
    return Rect.fromCenter(
      center: chip.center,
      width: from.width,
      height: from.height,
    );
  }

  /// Distribution : pioche → chaque carte de ta main, puis un dos vers chaque adversaire.
  void _distribute() {
    final from = _rectOf(_key('stock'));
    if (from == null) return;
    final g = _c.game;
    // Tour de table : chaque carte part vers sa place, dans l'ordre droite, haut, gauche, moi (#532).
    final mine = _c.hand;
    // Tailles rangées par position à l'écran (la mienne en premier).
    final handSizes = [
      for (final seat in _table.fromLocal) g.hands[seat].length,
    ];
    final rounds = handSizes.fold<int>(mine.length, math.max);
    final flights = <CardFlight>[];
    for (var k = 0; k < rounds; k++) {
      for (var i = 0; i < ramiDealSeatOrder.length; i++) {
        final seat = _table.seatAt(ramiDealSeatOrder[i]);
        // Un tour par carte, et dans le tour un décalage court : droite, haut, gauche, moi.
        final delay = ramiDealStep * k + ramiDealSeatStagger * i;
        if (seat == _me) {
          if (k >= mine.length) continue;
          final card = mine[k];
          flights.add(
            CardFlight(
              from: from,
              to: () => _rectOf(_key('hand:${card.id}')),
              child: RamiCardView(card: card, width: from.width),
              delay: delay,
              duration: ramiDealFlight,
              landingId: card.id,
            ),
          );
        } else {
          if (k >= g.hands[seat].length) continue;
          flights.add(
            CardFlight(
              from: from,
              to: () => _seatTarget(seat, from),
              child: RamiBackView(
                width: from.width,
                asset: ramiDealBackAsset(g.hands[seat][k]),
              ),
              delay: delay,
              duration: ramiDealFlight,
            ),
          );
        }
      }
    }
    // Un son par carte qui vole, sur toute la durée de la distribution (#1446).
    Sounds.playDealAt(ramiDealDelays(handSizes, ramiDealSeatOrder));
    // Les IA ne piochent qu'une fois toute la distribution finie (#1665).
    _c.beginAnimation();
    flyAfterRender(flights, onSettled: _c.endAnimation);
  }

  void _drawFromStock(double width) {
    _closeScores();
    final from = _rectOf(_key('stock'));
    final pile = _rectOf(_key('discard'));
    final before = {for (final card in _c.hand) card.id};
    final prevRecycles = _c.game.recycles;
    final discardSize = _c.game.discard.length;
    _c.drawFromStock();
    if (from == null) return;
    // Recyclage (#646) : la défausse vole vers la pioche, puis la carte part vers la main.
    final recycled = _c.game.recycles > prevRecycles;
    final recycleCount = recycled ? ramiRecycleFlightCount(discardSize) : 0;
    final flights = <CardFlight>[];
    if (pile != null) {
      for (var i = 0; i < recycleCount; i++) {
        flights.add(_recycleFlight(pile, _c.game.stock, i));
      }
    }
    final drawn = _c.hand.where((card) => !before.contains(card.id));
    if (drawn.isNotEmpty) {
      final id = drawn.first.id;
      flights.add(CardFlight(
        from: from,
        to: () => _rectOf(_key('hand:$id')),
        child: RamiBackView(
          width: width,
          asset: ramiBackAssetOf(drawn.first),
        ),
        delay: ramiRecycleTotal(recycleCount),
        landingId: id,
      ));
    }
    flyAfterRender(flights);
  }

  /// Une carte de la défausse qui revient dans la pioche (#646), décalée de [index] pas.
  CardFlight _recycleFlight(Rect pile, List<rules.RamiCard> stock, int index) {
    return CardFlight(
      from: pile,
      to: () => _rectOf(_key('stock')),
      child: RamiBackView(
        width: pile.width,
        asset: ramiStockBackAsset(stock),
      ),
      delay: ramiRecycleStagger * index,
      duration: ramiRecycleFlight,
    );
  }

  Widget _piles(double width, rules.RamiState g) {
    final c = _c;
    final top = c.top;
    // Le tas garde la carte précédente pendant le vol de la nouvelle (#346).
    final shown = ramiDiscardShown(g.discard, landing);
    final covered = top != null && landing.contains(top.id);
    final discardHover = c.canDiscard && _drag?.target is RamiDropDiscard;
    final discardLit = discardHover || _discardFlash;
    final VoidCallback? onDiscardTap;
    if (c.canDraw && !covered) {
      onDiscardTap = () {
        _closeScores();
        c.drawFromDiscard();
      };
    } else {
      onDiscardTap = c.canDiscard ? _onDiscardTap : null;
    }
    // #1220 : pioche au-dessus de la défausse, à droite de la table.
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                PulseGlow(
                  active: c.canDraw,
                  child: GestureDetector(
                    onTap: c.canDraw ? () => _drawFromStock(width) : null,
                    child: Container(
                      key: _key('stock'),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(width * 0.14),
                        border: c.canDraw
                            ? Border.all(color: _goldColor, width: 3)
                            : null,
                      ),
                      child: RamiBackView(
                        width: width,
                        asset: ramiStockBackAsset(g.stock),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 12),
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              key: _key('discard'),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(width * 0.14),
                border:
                    discardLit ? Border.all(color: _goldColor, width: 3) : null,
              ),
              child: shown == null
                  // Défausse vide (début de manche) : on peut quand même y défausser un tap.
                  ? GestureDetector(
                      key: const ValueKey('discard_tap'),
                      onTap: c.canDiscard ? _onDiscardTap : null,
                      child: Container(
                        width: width,
                        height: width * 1.4,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(width * 0.14),
                          border: Border.all(color: Colors.white54, width: 2),
                        ),
                      ),
                    )
                  : GestureDetector(
                      key: const ValueKey('discard_tap'),
                      onTap: onDiscardTap,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          AnimatedScale(
                            scale: _discardFlash ? 0.94 : 1,
                            duration: const Duration(milliseconds: 120),
                            child: RamiCardView(card: shown, width: width),
                          ),
                          // Icône : la défausse est la cible de la carte sélectionnée (#906).
                          if (c.canDiscard && c.selected.length == 1)
                            IgnorePointer(
                              child: Container(
                                key: _key('discard_hint'),
                                width: width * 0.42,
                                height: width * 0.42,
                                decoration: BoxDecoration(
                                  color: _goldColor,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: _frameColor,
                                    width: 2,
                                  ),
                                ),
                                child: Icon(
                                  Icons.south,
                                  color: _frameColor,
                                  size: width * 0.3,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
            ),
          ],
        ),
      ],
    );
  }

  /// Retour visuel bref quand la défausse est touchée (#885).
  bool _discardFlash = false;

  void _onDiscardTap() {
    _closeScores();
    setState(() => _discardFlash = true);
    Timer(const Duration(milliseconds: 180), () {
      if (mounted) setState(() => _discardFlash = false);
    });
    _c.discardSelected();
  }

  /// Avatar du propriétaire d'un paquet, ou null hors siège (#942).
  String? _ownerAvatar(int owner) =>
      owner >= 0 && owner < _avatarIds.length ? _avatarIds[owner] : null;

  AvatarState _ownerAvatarState(int owner, rules.RamiState g) =>
      owner >= 0 && owner < _table.count
          ? _avatarStateOf(owner, g)
          : AvatarState.neutral;

  /// Combinaison survolée par une carte glissée (surbrillance).
  bool _isHotMeld(Object? target, String id) =>
      _c.canPlay && target is RamiDropMeld && target.id == id;

  Widget _tableCards(
    double meldWidth,
    double areaWidth,
    double areaHeight,
    RamiPileFootprint pile,
    rules.RamiState g,
  ) {
    final c = _c;
    final target = _drag?.target;
    final hover = c.canPlay && target is RamiDropTable;
    final jokerShown = ramiJokerZonesShown(
      eligible: c.layEligible,
      jokerSelected: c.selectedIsJoker,
    );
    // Paquets posés puis en cours de pose ; rangés pour remplir les trous du haut.
    final melds = [
      for (final meld in g.table)
        _MeldView(
          key: _key('meld:${meld.id}'),
          cards: meld.cards,
          cardWidth: meldWidth,
          slotKey: (id) => _key('slot:$id'),
          owner: meld.owner,
          seats: _table,
          avatarId: _ownerAvatar(meld.owner),
          avatarState: _ownerAvatarState(meld.owner, g),
          hot: _isHotMeld(target, meld.id),
          eligible: c.layEligible,
          // Zones joker : seulement les côtés où la pose réussit ; brelans inchangés (#1394, #1935).
          jokerSides: jokerShown &&
                  c.selectedCardId != null &&
                  !rules.meldIsSet(meld.cards)
              ? ramiJokerSides(g, c.selectedCardId!, meld.id)
              : null,
          hiddenJokers: g.hiddenJokers[meld.id] ?? const [],
          arriving: landing,
          draggingId: _drag?.id,
          onTap: c.layEligible
              ? (right) => c.layOffSelected(meld.id, right: right)
              : null,
          onLongPress: c.takeBackAction(meld.id),
          // Glisser une carte d'un paquet du tour vers la main ou un autre paquet (#898).
          onCardPointerDown: (i, event) {
            final card = meld.cards[i];
            if (card.isJoker) return;
            _onPointerDown(event, card.id, fromMeld: meld.id, card: card);
          },
        ),
    ];
    final sizes = [
      for (final meld in g.table) meld.cards.length,
    ];
    final packed = ramiPackMeldsAround(
      sizes,
      meldWidth,
      areaWidth,
      areaHeight,
      pile,
    );
    final rowOf = packed ?? List<int>.generate(sizes.length, (i) => i);
    final rowCount =
        rowOf.isEmpty ? 0 : rowOf.reduce((a, b) => a > b ? a : b) + 1;
    // Une rangée de paquets, de gauche à droite ; la pile reste à droite du tapis (#1236).
    Widget rowWidget(int r) {
      final items = <Widget>[];
      for (var i = 0; i < melds.length; i++) {
        if (rowOf[i] != r) continue;
        if (items.isNotEmpty) items.add(const SizedBox(width: 3));
        items.add(melds[i]);
      }
      return Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: items,
      );
    }

    // Un seul tapis : pas de cadre ni de fond de séparation autour des paquets (#1227).
    // Seule la surbrillance de dépôt reste visible.
    final table = Container(
      key: _key('table'),
      width: double.infinity,
      padding: const EdgeInsets.all(6),
      decoration: hover
          ? BoxDecoration(
              color: _goldColor.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(12),
            )
          : null,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (g.table.isEmpty)
              SizedBox(
                width: double.infinity,
                child: Text(
                  c.canPlay ? Strings.ramiDropHint : Strings.ramiNoMeld,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            for (var r = 0; r < rowCount; r++) ...[
              if (r > 0) const SizedBox(height: 3),
              rowWidget(r),
            ],
            if (c.canPoseSelection || c.draftCards.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 3),
                child: Wrap(
                  spacing: 3,
                  runSpacing: 3,
                  children: [
                    // Sélection valide : emplacement « + » à la fin des paquets, tap = pose (#1095).
                    // Paquet en cours : cartes glissées sur le tapis, pas encore valides (#874).
                    if (c.draftCards.isNotEmpty)
                      _MeldView(
                        cards: c.draftCards,
                        cardWidth: meldWidth,
                        owner: _me,
                        seats: _table,
                        avatarId: _ownerAvatar(_me),
                        onTap: (_) => c.removeFromDraft(c.draftIds.last),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
    // Sélection valide : un tap sur le tapis la pose, sans aperçu avant la pose (#972).
    return GestureDetector(
      onTap: c.canPoseSelection ? c.pose : null,
      child: table,
    );
  }

  /// Main du joueur (#141) : les cartes se chevauchent. La carte sélectionnée ou déplacée
  /// passe au-dessus des autres (z-order). Si la main est trop longue, le pas se resserre.
  Widget _handRow(double cardWidth) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final c = _c;
        final hand = c.displayed;
        final selected = c.selected;
        final n = hand.length;
        final maxW = constraints.maxWidth;
        // Taille de carte fixe (#896) : seul le chevauchement se resserre.
        final width = cardWidth;
        _handCardWidth = width;
        // Les cartes inclinées débordent de la case : la main se resserre de ce débordement (#1164).
        final inset = ramiHandSideInset(n, width);
        final avail = ramiHandAvailableWidth(maxW, inset);
        final step = ramiHandStep(n, width, avail);
        final total = n == 0 ? 0.0 : width + step * (n - 1);
        // Place réservée au-dessus de la main pour la carte sélectionnée qui monte (#906).
        final lift = width * ramiSelectLift;
        // Grande main : deux rangées, plus haut sur le tapis (#2209).
        final topCount = ramiHandTopCount([
          for (var j = 0; j < n - 1; j++)
            c.links.sameGroup(hand[j].id, hand[j + 1].id),
        ], twoRows: _twoRows);
        final height = topCount > 0
            ? ramiHandTwoRowsHeight(width, topCount, n - topCount)
            : width * 1.4 + 8 + lift + ramiHandArcMaxDrop(n, width);
        // Main centrée dans le tapis (#1416).
        final pad = ramiHandCenterPad(inset, avail, total);

        // Glisser au-dessus de la main : la carte quitte sa place, les autres s'écartent
        // à l'endroit où elle va atterrir.
        final dragId = _drag?.id;
        final target = _drag?.target;
        final RamiDropHand? hover =
            target is RamiDropHand && target.id != dragId ? target : null;
        final shown = hover == null
            ? hand
            : hand.where((card) => card.id != dragId).toList();
        final m = shown.length;
        var gapAt = -1;
        if (hover != null) {
          final at = shown.indexWhere((card) => card.id == hover.id);
          if (at >= 0) {
            gapAt = hover.after ? at + 1 : at;
          }
        }

        // Pendant un dépôt, la main se remet en place pour ouvrir un vrai emplacement :
        // l'ouverture est retirée de la largeur, puis le pas se resserre pour la tenir.
        final gap = gapAt >= 0 ? width * ramiGapRatio : 0.0;
        final spreadStep = ramiHandStep(m, width, avail - gap);
        final spreadTotal = m == 0 ? 0.0 : width + spreadStep * (m - 1) + gap;
        final spreadPad = ramiHandCenterPad(inset, avail, spreadTotal);

        // Ordre de dessin : de gauche à droite, la carte déplacée en dernier.
        final dragAt = shown.indexWhere((card) => card.id == dragId);
        final order = ramiDrawOrder(m, dragAt >= 0 ? dragAt : null);

        // Paquets liés (#2018) : positions absolues, sinon pas uniforme (voir leftOf).
        final linkedLefts = _linkedHandLefts(
          c,
          shown,
          gapAt,
          width,
          avail,
          inset,
        );
        double leftOf(int j) {
          if (linkedLefts != null) return linkedLefts[j];
          final origin = gapAt >= 0 ? spreadPad : pad;
          final stride = gapAt >= 0 ? spreadStep : step;
          return origin + j * stride + ramiGapOffset(j, gapAt, width);
        }

        // Rangées (#2209) : la carte glissée quitte sa rangée, les autres y restent.
        final dragIndex = hand.indexWhere((card) => card.id == dragId);
        final back = topCount > 0 && hover != null && dragIndex >= 0
            ? topCount - (dragIndex < topCount ? 1 : 0)
            : topCount;
        _handBackRow = {for (var j = 0; j < back; j++) shown[j].id};
        final hoverAt =
            hover == null ? -1 : shown.indexWhere((c) => c.id == hover.id);

        // Éventail en arc : chaque carte s'incline autour de son bas, les bords descendent.
        final places = <({double left, double top, double angle})>[];
        if (topCount == 0) {
          for (var j = 0; j < m; j++) {
            final angle = ramiHandArcAngle(j, m);
            places.add((
              left: leftOf(j),
              top: lift + ramiHandArcDrop(angle, width),
              angle: angle,
            ));
          }
        } else {
          for (final (start, end) in [(0, back), (back, m)]) {
            final count = end - start;
            final gapHere = hoverAt >= start && hoverAt < end;
            final lefts = ramiHandRowLefts(
              joinedToNext: [
                for (var j = start; j < end - 1; j++)
                  c.links.sameGroup(shown[j].id, shown[j + 1].id),
              ],
              count: count,
              width: width,
              maxW: maxW,
              gapAt: gapHere ? gapAt - start : -1,
            );
            final rowTop = lift + (start == 0 ? 0 : width * ramiHandRowOffset);
            for (var j = 0; j < count; j++) {
              final angle = ramiHandRowAngle(j, count);
              places.add((
                left: lefts[j],
                top: rowTop + ramiHandArcDrop(angle, width),
                angle: angle,
              ));
            }
          }
        }

        // Jamais de défilement : la main tient toujours sur la largeur (#922).
        return SizedBox(
          key: _key('handrow'),
          width: maxW,
          height: height,
          // Une seule animation pour la main, peinte sans relayout (#1623).
          child: RamiHandSpread(
            duration: const Duration(milliseconds: 260),
            hop: width * ramiHandHopRatio,
            slots: [
              for (final j in order)
                RamiHandSlot(
                  id: shown[j].id,
                  left: places[j].left,
                  top: places[j].top,
                  angle: places[j].angle,
                  child: Transform.rotate(
                    angle: places[j].angle,
                    alignment: Alignment.bottomCenter,
                    child: _handCard(
                      shown[j],
                      width,
                      selected: selected.contains(shown[j].id),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  /// Positions absolues des cartes de la main quand des paquets sont liés (#2018), ou null.
  /// Pas de dépôt en cours (gapAt >= 0) : la main garde son écartement habituel.
  List<double>? _linkedHandLefts(
    RamiController c,
    List<rules.RamiCard> shown,
    int gapAt,
    double width,
    double avail,
    double inset,
  ) {
    if (c.links.isEmpty || gapAt >= 0 || shown.isEmpty) return null;
    final joined = [
      for (var j = 0; j < shown.length - 1; j++)
        c.links.sameGroup(shown[j].id, shown[j + 1].id),
    ];
    final relative = ramiHandLinkedLefts(joined, width, avail);
    final origin = ramiHandCenterPad(inset, avail, relative.last + width);
    return [for (final left in relative) origin + left];
  }

  Widget _handCard(
    rules.RamiCard card,
    double width, {
    required bool selected,
  }) {
    final dragged = _drag?.id == card.id;
    final arriving = landing.contains(card.id);
    // La remontée est appliquée hors du Listener : la zone de tap et la zone de dépôt suivent
    // la carte affichée, sans bande vide sous une carte sélectionnée (#1248).
    // La carte sélectionnée jaillit avec un léger rebond (#2209).
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: selected ? -width * ramiSelectLift : 0),
      duration: const Duration(milliseconds: 160),
      curve: Curves.easeOutBack,
      builder: (context, dy, child) =>
          Transform.translate(offset: Offset(0, dy), child: child),
      child: Listener(
        key: _key('hand:${card.id}'),
        behavior: HitTestBehavior.opaque,
        onPointerDown: (event) => _onPointerDown(event, card.id),
        onPointerMove: _onPointerMove,
        onPointerUp: _onPointerUp,
        onPointerCancel: (_) => _onPointerCancel(),
        child: Opacity(
          opacity: dragged ? 0.3 : (arriving ? 0 : 1),
          child: _linkTint(
            card.id,
            width,
            RamiCardView(card: card, width: width, selected: selected),
          ),
        ),
      ),
    );
  }

  /// Liseré de couleur propre à chaque paquet lié (#2018), pour les repérer d'un coup d'œil.
  Widget _linkTint(String id, double width, Widget card) {
    final group = _c.links.groupIndexOf(id);
    if (group == null) return card;
    final color = Color(
      ramiLinkColorValues[group % ramiLinkColorValues.length],
    );
    return Stack(
      children: [
        card,
        Positioned.fill(
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(width * 0.08),
                border: Border.all(color: color, width: 3),
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// Carte suivant le doigt pendant le glisser.
  Widget _dragOverlay(double handWidth) {
    // Couche plein écran : seule elle se reconstruit pendant le glisser (#1622).
    return Positioned.fill(
      child: ValueListenableBuilder<_Drag?>(
        valueListenable: _dragNotifier,
        builder: (context, drag, _) {
          if (drag == null) return const SizedBox.shrink();
          final c = _c;
          // Même taille que la carte dans la main (pas d'agrandissement pendant le glissement).
          final width = _handCardWidth > 0 ? _handCardWidth : handWidth;
          rules.RamiCard? card = drag.card;
          for (final item in c.hand) {
            if (item.id == drag.id) card = item;
          }
          // Pas de compteur du paquet pendant le glisser depuis la main (#889).
          return ValueListenableBuilder<Offset>(
            valueListenable: _dragPointer,
            builder: (context, local, _) {
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    left: local.dx - width / 2,
                    top: local.dy - width * 1.4 * 0.75,
                    child: IgnorePointer(
                      child: Transform.rotate(
                        angle: -0.09,
                        child: card == null
                            ? const SizedBox.shrink()
                            : RamiCardView(card: card, width: width),
                      ),
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  /// Texte de l'éclat d'annonce : qui a gagné la manche (#417).
  String _revealBurst(rules.RamiState g) {
    final winner = g.roundResult?.winner;
    if (winner == null) return 'FIN !';
    return winner == _me ? 'GAGNÉ !' : '${_nameOf(winner)} GAGNE !';
  }

  /// Fin de partie : même écran que Chkobba et Domino, avec le rang du joueur.
  Widget _matchEndCard(rules.RamiState g) {
    final rank = ramiRankOf(g.scores, _me);
    return GameEndCard(
      won: rank <= 2,
      title: ramiRankTitle(rank),
      score: '${g.scores[_me]}',
      standings: [
        for (final seat in ramiSeatOrder(g.scores))
          GameEndStanding(
            name: _nameOf(seat),
            score: '${g.scores[seat]} pts',
            winner: ramiRankOf(g.scores, seat) == 1,
          ),
      ],
      prefix: 'rami',
      revealed: _endSeq.revealed,
      onReplay: () => _deal(_c.restart),
    );
  }

  Widget _summary(rules.RamiState g) {
    return ColoredBox(
      color: Colors.black54,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: g.matchWinner != null ? _matchEndCard(g) : _roundPanel(g),
        ),
      ),
    );
  }

  /// Récapitulatif de manche.
  Widget _roundPanel(rules.RamiState g) {
    final result = g.roundResult!;
    final winner = result.winner;
    final title = winner == _me
        ? Strings.roundWon
        : winner == null
            ? Strings.drawExhausted
            : '${_nameOf(winner)} gagne la manche';
    return RoundResultPanel(
      title: title,
      badge: 'MANCHE ${g.round}',
      rows: [
        for (final seat in _table.fromLocal)
          RoundResultRow(
            name: _nameOf(seat),
            color: RoundResultColors.seat(_table.positionOf(seat)),
            avatarId: _avatarIds[seat],
            avatarState: _avatarStateOf(seat, g),
            value: signedScore(result.penalties[seat]),
            total: '${g.scores[seat]}',
            reason: ramiSeatReason(
              isWinner: winner == seat,
              opened: g.opened[seat],
            ),
            highlight: winner == seat,
          ),
      ],
      actions: [
        DialogButton(
          label: Strings.nextRoundButton,
          onTap: () => _deal(_c.nextRound),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Widgets auxiliaires
