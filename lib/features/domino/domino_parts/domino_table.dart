part of '../domino_screen.dart';

/// Défausse (pioche) du Domino : plus grande ; pulsation discrète quand le joueur doit piocher (#1132).
/// Nombre de pierres empilées sous la pierre du dessus, selon le reste de la pioche (#2203).
int dominoPileLayers(int count) =>
    count <= 1 ? 0 : math.min(4, (count - 1) ~/ 6 + 1);

/// Angle d'un retournement de pierre piochée à la progression [t] (0 à 1) (#2203).
/// Le dos tourne jusqu'à être de profil (t = 0,5), puis la face arrive à l'endroit.
double dominoFlipAngle(double t) {
  final p = t.clamp(0.0, 1.0);
  return p < 0.5 ? math.pi * p : math.pi * p - math.pi;
}

/// Défausse (pioche) du Domino : pile 3D de pierres, pulsation quand le joueur doit piocher (#1132, #2203).
class DominoPile extends StatelessWidget {
  const DominoPile({
    super.key,
    required this.unit,
    required this.count,
    required this.bounce,
    this.tileKey,
  });

  final double unit;
  final int count;

  /// Vrai : le joueur n'a plus de pierre jouable, il doit cliquer sur la défausse.
  final bool bounce;

  /// Repère de la pierre de pioche : le vol part de sa position réelle (#1379).
  final Key? tileKey;

  @override
  Widget build(BuildContext context) {
    final layers = dominoPileLayers(count);
    return Semantics(
      label: tf('sBoneyard', {'n': '$count'}),
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: unit * 2.8,
            height: unit * 2.8,
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                // Pierres dessous : tranche ivoire décalée vers le bas, légère dérive d'une couche à l'autre.
                for (var i = layers; i >= 1; i--)
                  Transform.translate(
                    offset: Offset(
                      (i.isEven ? 1 : -1) * unit * 0.03 * i,
                      unit * 0.05 * i,
                    ),
                    child: Container(
                      key: ValueKey('pile-layer-$i'),
                      width: unit * 1.4,
                      height: unit * 2.1,
                      decoration: BoxDecoration(
                        color: DominoPalette.backSide,
                        borderRadius: BorderRadius.circular(5),
                        border:
                            Border.all(color: DominoPalette.outline, width: 2),
                      ),
                    ),
                  ),
                PulseGlow(
                  active: bounce,
                  radius: 6,
                  child: Container(
                    key: tileKey,
                    width: unit * 1.4,
                    height: unit * 2.1,
                    child: const DominoBack(radius: 5),
                  ),
                ),
                Positioned(
                  right: -unit * 0.2,
                  top: -unit * 0.2,
                  child: Container(
                    constraints: BoxConstraints(minWidth: unit * 0.9),
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFFDF5),
                      shape: BoxShape.rectangle,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: Colors.black),
                    ),
                    child: Text(
                      '$count',
                      style: TextStyle(
                        fontSize: unit * 0.7,
                        fontWeight: FontWeight.w900,
                        color: const Color(0xFF20284B),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Libellé BD (#1156) : police Bangers, texte crème et contour d'encre + ombre dure.
          Text(
            t('draw'),
            style: TextStyle(
              fontFamily: 'Bangers',
              fontSize: unit * 0.8,
              letterSpacing: 1.5,
              color: ComicPalette.paper,
              shadows: _inkShadows(unit * 0.05),
            ),
          ),
        ],
      ),
    );
  }
}

/// Contour d'encre autour du texte (ombres dans 8 directions) puis ombre dure (#1156).
List<Shadow> _inkShadows(double w) {
  const ink = ComicPalette.ink;
  return [
    Shadow(offset: Offset(-w, 0), color: ink),
    Shadow(offset: Offset(w, 0), color: ink),
    Shadow(offset: Offset(0, -w), color: ink),
    Shadow(offset: Offset(0, w), color: ink),
    Shadow(offset: Offset(-w, -w), color: ink),
    Shadow(offset: Offset(w, -w), color: ink),
    Shadow(offset: Offset(-w, w), color: ink),
    Shadow(offset: Offset(w, w), color: ink),
    Shadow(offset: Offset(w * 2, w * 3), color: ink),
  ];
}

class _OpponentHand extends StatelessWidget {
  const _OpponentHand({
    super.key,
    required this.unit,
    required this.count,
    required this.seat,
  });

  final double unit;
  final int count;

  // Score et avatar de l'adversaire à droite (comme Chkobba) ; la pioche est en bas (#1040).
  final Widget seat;

  @override
  Widget build(BuildContext context) {
    // Hauteur naturelle : le médaillon adverse n'est plus réduit (#1039).
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: SizedBox(
            height: unit * 3.4,
            child: FittedBox(fit: BoxFit.scaleDown, child: _cards()),
          ),
        ),
        seat,
      ],
    );
  }

  // Au-delà de 7 pierres : 6 dos affichés, le 7ème porte « +n » (n = pierres restantes) (#1041).
  static const _maxSlots = 7;

  Widget _cards() {
    final shown = count > _maxSlots ? _maxSlots - 1 : count;
    final extra = count - shown;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < shown; i++) _cardPadding(_back()),
        if (extra > 0) _cardPadding(_more(extra)),
      ],
    );
  }

  Widget _cardPadding(Widget child) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: unit * 0.15),
      child: child,
    );
  }

  Widget _back() {
    return SizedBox(
      width: unit * 1.9,
      height: unit * 3.4,
      child: const DominoBack(radius: 4),
    );
  }

  Widget _more(int n) {
    return Semantics(
      label: '+$n',
      excludeSemantics: true,
      child: Container(
        width: unit * 1.9,
        height: unit * 3.4,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: const Color(0xFFFFFDF5),
          borderRadius: BorderRadius.circular(3),
          border: Border.all(color: _edge, width: 2),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            '+$n',
            style: TextStyle(
              fontSize: unit * 0.9,
              fontWeight: FontWeight.w900,
              color: const Color(0xFF20284B),
            ),
          ),
        ),
      ),
    );
  }
}

const _edge = Color(0xFF24364B);

// Dégradé des dos de pierre : adversaire et pierres en vol (#1379).

class _Table extends StatelessWidget {
  const _Table({
    required this.unit,
    required this.sm,
    required this.controller,
    required this.landing,
    required this.keyOf,
  });

  final double unit;
  final bool sm;
  final DominoController controller;

  // Pierres en route vers la chaîne, et repères des vols (#1380).
  final Set<String> landing;
  final GlobalKey Function(String name) keyOf;

  @override
  Widget build(BuildContext context) {
    final game = controller.game;
    final status = _status(controller);
    final ends = controller.chainEnds;

    return Container(
      key: const ValueKey('domino-table'),
      padding: EdgeInsets.symmetric(
        horizontal: sm ? 20 : 8,
        vertical: sm ? 8 : 12,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          children: [
            // Tapis : rayures blanches 4px (opacité 0.08 × 0.08), points noirs 8px (opacité 0.1).
            const Positioned.fill(
              child: StripePattern(
                period: 4,
                width: 2,
                color: Color(0x02FFFFFF),
              ),
            ),
            const Positioned.fill(
              child: StripePattern(
                period: 4,
                width: 2,
                color: Color(0x02FFFFFF),
                vertical: true,
              ),
            ),
            const Positioned.fill(
              child: DotPattern(
                spacing: 8,
                radius: 1,
                color: Color(0x1A000000),
              ),
            ),
            Column(
              children: [
                Semantics(
                  liveRegion: true,
                  child: Text(
                    status,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: sm ? 14 : 11,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                      shadows: const [
                        Shadow(offset: Offset(1, 1), color: Color(0xFF123B2B)),
                      ],
                    ),
                  ),
                ),
                SizedBox(height: sm ? 6 : 8),
                Expanded(
                  child: game.chain.isEmpty
                      ? Center(
                          child: Text(
                            'La première pierre ouvre la partie',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: Colors.white.withValues(alpha: 0.45),
                            ),
                          ),
                        )
                      : DominoChain(
                          chain: game.chain,
                          leftOpen: ends?.left ?? false,
                          rightOpen: ends?.right ?? false,
                          onEndTap: controller.playSelected,
                          openingId: controller.openingId,
                          litId: game.roundWinner == null
                              ? null
                              : controller.lastPlacedId,
                          landing: landing,
                          keyOf: keyOf,
                        ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _status(DominoController c) {
    final game = c.game;
    if (game.roundWinner != null) return 'Manche terminée';
    final playerTurn = game.turn == Player.player;
    if (game.chain.isEmpty) {
      return playerTurn
          ? 'À toi d’ouvrir la chaîne'
          : 'Le voisin ouvre la chaîne…';
    }
    if (!playerTurn) return 'Le voisin réfléchit…';
    if (c.selectedTile != null) return 'Touche l’extrémité où poser la pierre';
    if (c.playable.isNotEmpty) return 'Touche une pierre pour jouer';
    return game.boneyard.isNotEmpty
        ? 'Aucun coup possible : pioche'
        : 'Aucun coup possible : passe';
  }
}

/// Bouton « Passer » 3D (#1256) : remplace la défausse quand la pioche est vide.
class DominoPassButton extends StatelessWidget {
  const DominoPassButton({
    super.key,
    required this.unit,
    required this.bounce,
  });

  final double unit;

  /// Vrai : le joueur ne peut rien poser et doit passer, le bouton pulse.
  final bool bounce;

  @override
  Widget build(BuildContext context) {
    final face = unit * 1.6;
    return Semantics(
      label: t('pass'),
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: unit * 2.8,
            height: unit * 2.8,
            child: Center(
              child: PulseGlow(
                active: bounce,
                radius: 8,
                child: Container(
                  width: face,
                  height: face,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [ComicPalette.gold, ComicPalette.orange],
                    ),
                    border: Border.all(color: ComicPalette.ink, width: 2.5),
                    boxShadow: [
                      // Épaisseur 3D : bord sombre décalé vers le bas.
                      BoxShadow(
                        offset: Offset(0, unit * 0.22),
                        color: ComicPalette.orange,
                      ),
                      BoxShadow(
                        offset: Offset(0, unit * 0.26),
                        color: ComicPalette.ink,
                      ),
                    ],
                  ),
                  // Reflet brillant en haut pour l'effet bouton bombé.
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Positioned(
                        top: face * 0.1,
                        left: face * 0.18,
                        right: face * 0.18,
                        child: Container(
                          height: face * 0.26,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(999),
                            color: ComicPalette.white.withValues(alpha: 0.5),
                          ),
                        ),
                      ),
                      Icon(
                        Icons.skip_next_rounded,
                        size: face * 0.6,
                        color: ComicPalette.paper,
                        shadows: _inkShadows(unit * 0.03),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Text(
            t('pass').toUpperCase(),
            style: TextStyle(
              fontFamily: 'Bangers',
              fontSize: unit * 0.8,
              letterSpacing: 1.5,
              color: ComicPalette.paper,
              shadows: _inkShadows(unit * 0.05),
            ),
          ),
        ],
      ),
    );
  }
}
