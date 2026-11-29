part of '../ludo_screen.dart';

/// Table de Ludo (#1117) : un seul tapis en feutre, un pod (avatar + dé) dans
/// chaque coin, le plateau au centre légèrement basculé pour un effet 3D.
class _LudoTable extends StatelessWidget {
  const _LudoTable({required this.controller, required this.avatarIds});

  final LudoController controller;
  final Map<LudoColor, String> avatarIds;

  @override
  Widget build(BuildContext context) {
    return FeltPanel(
      padding: const EdgeInsets.all(12),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final side = ludoTableBoardSide(
            constraints.maxWidth,
            constraints.maxHeight,
          );
          return Stack(
            clipBehavior: Clip.none,
            children: [
              Center(child: _TableBoard(controller: controller, side: side)),
              ...LudoColor.values.map(_cornerPod),
            ],
          );
        },
      ),
    );
  }

  /// Pod du coin de [color] : haut/bas et gauche/droite suivent [ludoCorner].
  Widget _cornerPod(LudoColor color) {
    final corner = ludoCorner(color);
    final top = corner.row == 0;
    final left = corner.col == 0;
    return Positioned(
      top: top ? ludoTableGap : null,
      bottom: top ? null : ludoTableGap,
      left: left ? -ludoCornerOverlap : null,
      right: left ? null : -ludoCornerOverlap,
      child: SizedBox(
        width: ludoCornerWidth,
        child: _PlayerCard(
          controller: controller,
          color: color,
          active: controller.shownTurn == color && !controller.roundOver,
          avatarId: avatarIds[color] ?? defaultAvatar.id,
          compact: true,
        ),
      ),
    );
  }
}

/// Plateau posé sur le tapis : léger basculement, épaisseur et ombre portée.
class _TableBoard extends StatelessWidget {
  const _TableBoard({required this.controller, required this.side});

  final LudoController controller;
  final double side;

  @override
  Widget build(BuildContext context) {
    final tilt = Matrix4.identity();
    tilt.setEntry(3, 2, 0.001);
    tilt.rotateX(0.3);
    return Transform(
      alignment: Alignment.center,
      transform: tilt,
      child: SizedBox(
        width: side,
        height: side,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            // Épaisseur du plateau : une couche brune décalée, avec son ombre.
            Positioned.fill(
              child: Transform.translate(
                offset: const Offset(0, 10),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: _brown,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x80000000),
                        blurRadius: 18,
                        offset: Offset(0, 12),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Positioned.fill(child: _Board(controller: controller)),
          ],
        ),
      ),
    );
  }
}
