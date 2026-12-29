part of '../ludo_screen.dart';

/// Avatar de chaque couleur (issue #553) : le joueur humain (premier de
/// [ludoHumanOrder]) garde son profil, les autres reçoivent les avatars IA.
Map<LudoColor, String> ludoAvatarByColor(List<String> ids) {
  final human = ludoHumanOrder.first;
  final result = <LudoColor, String>{};
  var next = 1;
  for (final color in LudoColor.values) {
    result[color] = color == human ? ids.first : ids[next++];
  }
  return result;
}

/// Le lancer 3D ne se joue qu'à la pose du dé, tant que le joueur n'a pas encore
/// joué son pion (phase move). Après le coup, le dé reste affiché sans rejouer (#1071).
bool ludoDieShouldTumble(bool rolledHere, LudoPhase phase) {
  return rolledHere && phase == LudoPhase.move;
}

/// Vainqueur de la partie : premier du classement, seulement une fois finie.
List<int> _ludoWinners(LudoController controller) {
  final rankings = controller.game.rankings;
  if (rankings.isEmpty) return const [];
  return [rankings.first.index];
}

class _Header extends StatelessWidget {
  const _Header({required this.controller, required this.difficulty});

  final LudoController controller;

  /// Niveau de la partie : teinte la coupe (4 pions à faire arriver).
  final Difficulty difficulty;

  @override
  Widget build(BuildContext context) {
    final count = controller.playerCount;
    // Avatars (#621) : désormais sur chaque carte joueur, plus en haut de l'écran.
    return GameHeader(
      onMenu: () => Navigator.of(context).maybePop(),
      center: Expanded(
        child: Column(
          children: [
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 6,
              children: [
                Text(
                  count == 1
                      ? t('ludoPlayerOne')
                      : tf('ludoPlayers', {'n': '$count'}),
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ],
            ),
          ],
        ),
      ),
      // Coupe teintée selon la difficulté (4 pions à faire arriver).
      trailing: TrophyBadge(
        target: 4,
        size: 36,
        tint: difficultyTint(difficulty),
        // Ludo n'a pas de score cumulé : la coupe montre les pions arrivés par couleur (#1084).
        onTap: () => showGameScores(
          context,
          target: 4,
          difficulty: difficulty,
          // Le tapis de Ludo est le plateau crème : le panneau le reprend (#1778).
          feltDecoration: const BoxDecoration(color: ComicPalette.paper),
          textColor: ComicPalette.ink,
          rows: [
            for (final color in controller.game.seats)
              GameScoreRow(
                label: _colorName(color, controller.solo),
                value: controller.game.tokens
                    .where((t) => t.color == color && t.progress == ludoFinish)
                    .length,
              ),
          ],
          onStats: () => openGameStats(context, game: 'ludo', title: 'Ludo'),
        ),
      ),
    );
  }
}

/// Taille du dé affiché sur la carte d'un joueur (#621 : agrandi).
const _dieSize = 52.0;

/// Une rangée de deux cartes joueurs. La rangée du haut (rouge, vert) est retournée à 180°.
class _PlayerRow extends StatelessWidget {
  const _PlayerRow({
    required this.controller,
    required this.top,
    required this.avatarIds,
    this.faceToFace = false,
  });

  final LudoController controller;
  final bool top;

  /// Tourne les cartes des joueurs humains de cette rangée (#2345).
  final bool faceToFace;

  /// Avatar par couleur (issue #553).
  final Map<LudoColor, String> avatarIds;

  @override
  Widget build(BuildContext context) {
    // Seules les cartes des joueurs actifs (#2168) : une partie à 2 n'affiche que 2 cartes.
    final candidates = top
        ? const [LudoColor.red, LudoColor.green]
        : const [LudoColor.blue, LudoColor.yellow];
    final colors = [
      for (final c in candidates)
        if (controller.game.seats.contains(c)) c,
    ];
    if (colors.isEmpty) return const SizedBox.shrink();
    return Row(
      children: [
        for (final color in colors)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: _PlayerSlot(
                controller: controller,
                color: color,
                top: top,
                turned: faceToFace && controller.humans.contains(color),
                avatarId: avatarIds[color] ?? defaultAvatar.id,
              ),
            ),
          ),
      ],
    );
  }
}

/// Carte joueur avec sa flèche orange. La flèche est posée hors de la rotation,
/// côté plateau, et pointe vers la carte active.
class _PlayerSlot extends StatelessWidget {
  const _PlayerSlot({
    required this.controller,
    required this.color,
    required this.top,
    required this.turned,
    required this.avatarId,
  });

  final LudoController controller;
  final LudoColor color;
  final bool top;
  final bool turned;
  final String avatarId;

  @override
  Widget build(BuildContext context) {
    final active = controller.shownTurn == color && !controller.roundOver;
    final card = _PlayerCard(
      controller: controller,
      color: color,
      active: active,
      avatarId: avatarId,
    );
    final arrow = Center(
      child: Opacity(
        opacity: active ? 1 : 0,
        child: Icon(
          top ? Icons.arrow_drop_up : Icons.arrow_drop_down,
          size: 30,
          color: const Color(0xFFFF8A00),
        ),
      ),
    );
    // Face à face (#2345) : la carte se lit depuis le côté d'en face. Le RotatedBox reste
    // toujours présent pour que la bascule ne recrée pas la carte (ni ne rejoue le dé).
    final facing = RotatedBox(quarterTurns: turned ? 2 : 0, child: card);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: top ? [facing, arrow] : [arrow, facing],
    );
  }
}

class _PlayerCard extends StatelessWidget {
  const _PlayerCard({
    required this.controller,
    required this.color,
    required this.active,
    required this.avatarId,
  });

  final LudoController controller;
  final LudoColor color;
  final bool active;

  /// Avatar propre à ce joueur (#621) : un seul, entouré de sa couleur.
  final String avatarId;

  static const _grayscale = ColorFilter.matrix(<double>[
    0.2126,
    0.7152,
    0.0722,
    0,
    0,
    0.2126,
    0.7152,
    0.0722,
    0,
    0,
    0.2126,
    0.7152,
    0.0722,
    0,
    0,
    0,
    0,
    0,
    1,
    0,
  ]);

  /// Rang affiché sous l'avatar (#621 : le mot « au centre » n'est plus affiché).
  String _placeText(int place) {
    if (place == 0) return '';
    return '${place == 1 ? '1er' : '${place}e'} ✓';
  }

  @override
  Widget build(BuildContext context) {
    final game = controller.game;
    final tone = _toneOf(color).fill;
    final rolledHere = game.diceOwner == color && game.dice != null;
    final clickable = active && controller.canRoll;
    final finished = controller.roundOver;
    final winners = _ludoWinners(controller);
    final place = _placeText(game.rankings.indexOf(color) + 1);

    final die = KeyedSubtree(
      key: rolledHere
          ? ValueKey('roll-${game.rollId}')
          : ValueKey('idle-${color.name}'),
      child: LudoDie(
        value: controller.lastFaceOf(color),
        tone: tone,
        size: _dieSize,
        // Lancer bloquant (#1080) : après le passage de tour la phase est revenue à roll,
        // mais le dé de ce joueur doit quand même rouler avant de dire « non ».
        animate: ludoDieShouldTumble(rolledHere, game.phase) ||
            (rolledHere && controller.refusedColor == color),
        refused: controller.refusedColor == color,
      ),
    );
    final dieWidget = active
        ? _RollableDie(
            pulse: clickable,
            // Lancer consécutif (#857) : le dé affiche déjà ce tour-ci, il ne bouge
            // pas avant le clic ; seul le halo signale qu'il est cliquable.
            wobble: !(rolledHere && game.diceOwner == game.turn),
            onTap: clickable ? controller.roll : null,
            child: die,
          )
        : ColorFiltered(
            colorFilter: _grayscale,
            child: Opacity(opacity: 0.5, child: die),
          );

    // Hauteur fixe (#2180) : la carte active ne doit pas agrandir la rangée,
    // sinon le plateau centré remonte ou descend quand le tour change.
    return SizedBox(
      height: ludoPlayerCardHeight,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(8, 6, 6, 6),
        decoration: BoxDecoration(
          color: _cream,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: active ? const Color(0xFFFFD653) : _brown,
            width: active ? 3 : 2,
          ),
          boxShadow: active
              ? const [BoxShadow(color: Color(0x66FFD653), spreadRadius: 2)]
              : null,
        ),
        child: Row(
          children: [
            // Un seul avatar, entouré de la couleur du joueur (#621).
            // Le nom reste accessible (lecteur d'écran) mais n'est plus affiché.
            LudoCrowned(
              crowned: ludoLeader(game) == color,
              child: ReactionAnchor(
                seat: color.index,
                child: TurnAvatar(
                  tone: tone,
                  active: active,
                  baseSize: ludoAvatarSize,
                  activeSize: ludoActiveAvatarSize,
                  avatarId: avatarId,
                  state: gameAvatarState(
                    seat: color.index,
                    finished: finished,
                    winners: winners,
                  ),
                  semanticLabel: _colorName(color, controller.solo),
                ),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      LudoScore(game: game, color: color, fill: tone),
                      LudoScorePop(cells: ludoColorCells(game, color)),
                    ],
                  ),
                  if (place.isNotEmpty)
                    Text(
                      place,
                      style: const TextStyle(
                        color: Color(0x99202848),
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                ],
              ),
            ),
            LudoSixFlame(
              sixes: active ? game.sixes : 0,
              child: dieWidget,
            ),
          ],
        ),
      ),
    );
  }
}
