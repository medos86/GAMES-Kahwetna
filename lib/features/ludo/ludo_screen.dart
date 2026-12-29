import 'dart:async';
import '../../widgets/round_end_reveal.dart';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'package:flutter/foundation.dart' show ValueListenable;

import '../../core/audio/sounds.dart';
import '../../core/avatars/avatar_catalog.dart';
import '../../core/avatars/game_avatars.dart';
import '../../game/ludo.dart';
import '../../core/menu/menu_models.dart';
import 'fx/ludo_frame_effects.dart';
import 'fx/ludo_frame_gauge.dart';
import 'fx/ludo_iguana_decor.dart';
import 'fx/ludo_score.dart';
import 'fx/ludo_score_pop.dart';
import 'fx/ludo_crown.dart';
import 'fx/ludo_boom.dart';
import 'fx/ludo_six_flame.dart';
import 'fx/ludo_ghosts.dart';
import 'fx/ludo_danger.dart';
import 'ludo_controller.dart';
import 'ludo_face_to_face.dart';
import 'ludo_reactions.dart';
import '../../widgets/game_reactions.dart';
import 'ludo_layout.dart';
import 'ludo_pick.dart';
import '../../core/i18n/app_language.dart';
import '../../core/services/ad_free_service.dart';
import '../../core/services/game_end_watcher.dart';
import '../../core/services/interstitial_service.dart';
import '../../core/services/game_end_sequence.dart';
import '../../widgets/exit_guard.dart';
import '../../widgets/game_rays_background.dart';
import '../../widgets/game_scaffold.dart';
import '../../core/services/saved_game_store.dart';
import '../../core/theme/comic_palette.dart';
import '../../widgets/resume_game.dart';
import '../../widgets/game_header.dart';
import '../../widgets/pulse_glow.dart';
import '../../widgets/game_end_card.dart';
import '../../widgets/turn_avatar.dart';
import '../../widgets/difficulty_chip.dart';
import '../../widgets/game_scores_dialog.dart';
import '../../widgets/trophy_badge.dart';
import '../../core/stats/game_result_mapping.dart';
import '../stats/game_stats_entry.dart';

part 'ludo_parts/ludo_header_players.dart';
part 'ludo_parts/ludo_die.dart';
part 'ludo_parts/ludo_die_3d.dart';
part 'ludo_parts/ludo_board.dart';
part 'ludo_parts/ludo_finish_burst.dart';
part 'ludo_parts/ludo_footer_end.dart';

/// Clé partagée avec le mode sans pub (même nom que le web).
const _ink = Color(0xFF20284B);
const _cream = Color(0xFFFFF8E7);
const _brown = Color(0xFF4A2A10);

/// Étoile des cases sûres (#596, #623) : or doré, contraste ≥ 3:1 sur le crème.
const Color kLudoSafeStarColor = Color(0xFFB8860B);
const _pipAxis = [22.0, 50.0, 78.0];

/// Couleurs de joueurs (#597) : identiques aux valeurs de [_toneOf].
const kLudoFills = <LudoColor, Color>{
  LudoColor.red: Color(0xFFE53935),
  LudoColor.green: Color(0xFF2E9E3E),
  LudoColor.yellow: Color(0xFFE0A800),
  LudoColor.blue: Color(0xFF1E6FE0),
};

class _Tone {
  const _Tone(this.fill, this.dark, this.tint, this.name);
  final Color fill;
  final Color dark;
  final Color tint;
  final String name;
}

/// Palette Okabe-Ito (#597), distinguable en daltonisme ; voir [kLudoFills].
_Tone _toneOf(LudoColor color) => switch (color) {
      LudoColor.red => const _Tone(
          Color(0xFFE53935),
          Color(0xFF7A1010),
          Color(0xFFFFD9D6),
          'Rouge',
        ),
      LudoColor.green => const _Tone(
          Color(0xFF2E9E3E),
          Color(0xFF1B5E2A),
          Color(0xFFD6F2DC),
          'Vert',
        ),
      LudoColor.yellow => const _Tone(
          Color(0xFFE0A800),
          Color(0xFF6B4A00),
          Color(0xFFFFF1C2),
          'Jaune',
        ),
      LudoColor.blue => const _Tone(
          Color(0xFF1E6FE0),
          Color(0xFF0D3B80),
          Color(0xFFD6E6FA),
          'Bleu',
        ),
    };

String _colorName(LudoColor color, bool solo) =>
    solo && color == LudoColor.blue ? 'Toi' : _toneOf(color).name;

String _noteText(LudoNote note, bool solo) {
  String label(LudoColor c) => _colorName(c, solo);
  return switch (note) {
    // Formulé au passé : la note reste affichée après que le tour a changé (#155).
    NoMoveNote() => tf('ludoNoMoveNote', {'c': label(note.color)}),
    ThreeSixesNote() => tf('ludoThreeSixes', {'c': label(note.color)}),
    CapturedNote(:final victims) => _capturedText(victims.map(label)),
    FinishedNote(:final place) => _finishedText(label(note.color), place),
  };
}

String _capturedText(Iterable<String> names) =>
    tf('ludoCaptured', {'victims': names.join(', ')});

String _finishedText(String name, int place) {
  final rank = place == 1 ? t('ludoFirst') : tf('ludoNth', {'n': '$place'});
  return tf('ludoFinished', {'c': name, 'place': rank});
}

/// Écran du Ludo. Logique dans LudoController et lib/game/ludo.dart.
class LudoScreen extends StatefulWidget {
  const LudoScreen({
    super.key,
    required this.difficulty,
    required this.players,
    this.seats = 4,
  });

  final Difficulty difficulty;
  final int players;

  /// Places au total (2 à 4), joueurs humains et IA compris.
  final int seats;

  @override
  State<LudoScreen> createState() => _LudoScreenState();
}

class _LudoScreenState extends State<LudoScreen> {
  // Avatar de chaque couleur (issue #553), vide tant que le profil n'est pas lu.
  Map<LudoColor, String> _avatarByColor = const {};

  /// Carte du joueur d'en face tournée (#2345).
  bool _faceToFace = true;

  void _toggleFaceToFace() {
    setState(() => _faceToFace = !_faceToFace);
    unawaited(saveLudoFaceToFace(_faceToFace));
  }

  late final LudoController _controller = LudoController(
    store: const SharedPreferencesSavedGameStore(),
    playerCount: widget.players,
    seatCount: widget.seats,
    difficulty: _aiLevel(widget.difficulty),
  );
  final ValueListenable<bool> _adFree = AdFreeService.instance.active;
  final GameEndSequence _endSeq = GameEndSequence();
  late final GameEndWatcher _endWatcher = GameEndWatcher(
    isEnded: () => _controller.roundOver,
    onEnded: () {
      recordGameEnd(ludoRecord(
        rankings: _controller.game.rankings,
        humans: _controller.humans,
        difficulty: widget.difficulty.name,
        at: DateTime.now(),
      ));
      _endSeq.arm(InterstitialService.instance.onGameFinished);
    },
  );

  static AiLevel _aiLevel(Difficulty d) => aiLevelFor(AiLevel.values, d);

  final GameReactions _reactions = GameReactions();

  @override
  void initState() {
    super.initState();
    _reactions.watch(_controller, () => _controller.game, ludoReactions);
    InterstitialService.instance.preload();
    loadLudoFaceToFace().then((value) {
      if (mounted) setState(() => _faceToFace = value);
    });
    loadGameAvatars(seats: 4).then((ids) {
      if (mounted) setState(() => _avatarByColor = ludoAvatarByColor(ids));
    });
    _controller.addListener(_endWatcher.check);
    _controller.restore().then((_) {
      if (mounted) offerResume(context, _controller);
    });
    _adFree.addListener(_onAdFreeChanged);
  }

  @override
  void dispose() {
    _reactions.dispose();
    _endSeq.dispose();
    _adFree.removeListener(_onAdFreeChanged);
    _controller.removeListener(_endWatcher.check);
    _controller.dispose();
    super.dispose();
  }

  void _onAdFreeChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final landscapeShort = size.width > size.height && size.height <= 520;

    return ExitGuard(
      child: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) {
          final c = _controller;
          return ReactionScope(
            reactions: _reactions,
            child: GameScaffold(
              showAd: !_adFree.value,
              // Fond rayons propre au Ludo (#808).
              background: const GameRaysBackground(gameName: 'Ludo'),
              overlays: [
                if (c.roundOver)
                  Positioned.fill(
                    child: RoundEndReveal(
                      key: const ValueKey('ludo-end'),
                      burst: c.humans.contains(c.game.rankings.first)
                          ? t('endWon')
                          : t('endLost'),
                      // Tous les humains arrivés : les pions dorés ont déjà été montrés.
                      hold: c.humansDone
                          ? Duration.zero
                          : const Duration(milliseconds: 1100),
                      onRevealed: _endSeq.boardSettled,
                      child: _EndDialog(
                        revealed: _endSeq.revealed,
                        controller: c,
                      ),
                    ),
                  ),
                if (c.choiceOpen)
                  Positioned.fill(
                    child: _ChoiceDialog(
                      onFinish: c.finishGame,
                      onShowEnd: c.showEnd,
                    ),
                  ),
              ],
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
                child: Column(
                  children: [
                    _Header(controller: c, difficulty: widget.difficulty),
                    const SizedBox(height: 8),
                    Expanded(
                      child: landscapeShort
                          ? Row(
                              children: [
                                Expanded(
                                  child: Center(
                                    child: _Board(controller: c),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                SizedBox(
                                  width: size.width * ludoSideColumnFraction,
                                  // Défilable : sur paysage court, la colonne
                                  // déborderait (#340).
                                  child: SingleChildScrollView(
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        _PlayerRow(
                                          controller: c,
                                          top: true,
                                          avatarIds: _avatarByColor,
                                        ),
                                        const SizedBox(height: 8),
                                        _PlayerRow(
                                          controller: c,
                                          top: false,
                                          avatarIds: _avatarByColor,
                                        ),
                                        const SizedBox(height: 8),
                                        _Footer(controller: c),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            )
                          : Column(
                              children: [
                                _PlayerRow(
                                  controller: c,
                                  top: true,
                                  avatarIds: _avatarByColor,
                                  faceToFace:
                                      _faceToFace && c.humans.length > 1,
                                ),
                                const SizedBox(height: 8),
                                Expanded(
                                  child: Center(
                                    child: _Board(controller: c),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                _PlayerRow(
                                  controller: c,
                                  top: false,
                                  avatarIds: _avatarByColor,
                                ),
                                const SizedBox(height: 8),
                                _Footer(
                                  controller: c,
                                  toggle: c.humans.length > 1
                                      ? LudoFaceToFaceToggle(
                                          enabled: _faceToFace,
                                          onTap: _toggleFaceToFace,
                                        )
                                      : null,
                                ),
                              ],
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
