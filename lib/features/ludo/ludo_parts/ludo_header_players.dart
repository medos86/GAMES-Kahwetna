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
          rows: [
            for (final color in LudoColor.values)
              GameScoreRow(
                label: _colorName(color, controller.solo),
                value: controller.game.tokens
                    .where((t) => t.color == color && t.progress == ludoFinish)
                    .length,
              ),
          ],
        ),
      ),
    );
  }
}

/// Taille du dé affiché sur la carte d'un joueur (#621 : agrandi).
const _dieSize = 52.0;

/// Dé du pod de coin de la table (#1117).
const _cornerDieSize = 38.0;

class _PlayerCard extends StatelessWidget {
  const _PlayerCard({
    required this.controller,
    required this.color,
    required this.active,
    required this.avatarId,
    this.compact = false,
  });

  final LudoController controller;
  final LudoColor color;
  final bool active;

  /// Avatar propre à ce joueur (#621) : un seul, entouré de sa couleur.
  final String avatarId;

  /// Pod vertical (avatar au-dessus du dé) pour les coins de la table (#1117).
  final bool compact;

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
    final dieSize = compact ? _cornerDieSize : _dieSize;

    final die = KeyedSubtree(
      key: rolledHere
          ? ValueKey('roll-${game.rollId}')
          : ValueKey('idle-${color.name}'),
      child: LudoDie(
        value: controller.lastFaceOf(color),
        tone: tone,
        size: dieSize,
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

    // Un seul avatar, entouré de la couleur du joueur (#621).
    // Le nom reste accessible (lecteur d'écran) mais n'est plus affiché.
    final avatar = TurnAvatar(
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
    );
    final decoration = BoxDecoration(
      color: _cream,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(
        color: active ? const Color(0xFFFFD653) : _brown,
        width: active ? 3 : 2,
      ),
      boxShadow: active
          ? const [BoxShadow(color: Color(0x66FFD653), spreadRadius: 2)]
          : null,
    );

    if (compact) {
      return Container(
        padding: const EdgeInsets.fromLTRB(4, 4, 4, 6),
        decoration: decoration,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            avatar,
            if (place.isNotEmpty)
              Text(
                place,
                style: const TextStyle(
                  color: Color(0x99202848),
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            const SizedBox(height: 4),
            dieWidget,
          ],
        ),
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(8, 6, 6, 6),
      decoration: decoration,
      child: Row(
        children: [
          avatar,
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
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
          dieWidget,
        ],
      ),
    );
  }
}
