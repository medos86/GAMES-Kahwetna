import 'package:material_ui/material_ui.dart';

import '../../game/chkobba.dart';
import 'chkobba_board_logic.dart';

/// Rangée de cartes partagée par le solo et le mode en ligne : éventail pour la
/// main et l'adversaire, ou rangée droite. Chaque carte garde son emplacement.

/// Place chaque carte dans son emplacement (0 à 2) ; `null` = emplacement vide.
List<ChkobbaCard?> handLayout(Map<String, int> slots, List<ChkobbaCard> cards) {
  final layout = List<ChkobbaCard?>.filled(3, null);
  for (final card in cards) {
    final slot = slots[card.id];
    if (slot != null && slot < layout.length) layout[slot] = card;
  }
  return layout;
}

/// Trois emplacements fixes : une carte garde sa place quand une autre part (#494).
class ChkobbaHand extends StatefulWidget {
  const ChkobbaHand({
    required this.cards,
    required this.width,
    required this.height,
    required this.builder,
    this.arc = false,
    this.mirror = false,
  });

  final List<ChkobbaCard> cards;

  /// Cartes en éventail (arc), comme en main.
  final bool arc;

  /// Éventail retourné (adversaire, en haut de l'écran).
  final bool mirror;
  final double width;
  final double height;
  final Widget Function(ChkobbaCard card) builder;

  @override
  State<ChkobbaHand> createState() => _ChkobbaHandState();
}

class _ChkobbaHandState extends State<ChkobbaHand> {
  Map<String, int> _slots = {};

  /// Éventail : cartes qui se chevauchent, le milieu reste droit, les bords
  /// penchent vers l'extérieur et descendent (arc en arc-en-ciel), ou montent
  /// pour l'adversaire.
  Widget _fan(int slot, Widget child) {
    if (!widget.arc) return child;
    final t = slot - 1; // -1, 0, 1
    final dir = widget.mirror ? -1.0 : 1.0;
    return Transform.translate(
      offset: Offset(0, dir * t.abs() * 10),
      child: Transform.rotate(
        angle: t * 0.22 * dir,
        alignment: widget.mirror ? Alignment.topCenter : Alignment.bottomCenter,
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    _slots = assignTableSlots(_slots, [for (final c in widget.cards) c.id]);
    final layout = handLayout(_slots, widget.cards);
    if (widget.arc) {
      // Éventail : la carte garde son format (480 x 707) ; chaque carte
      // recouvre la précédente d'environ 45 %.
      final byHeight = widget.height * 480 / 707;
      final faceW = widget.width < byHeight ? widget.width : byHeight;
      final step = faceW * 0.55;
      return SizedBox(
        width: faceW + 2 * step,
        height: widget.height + 14,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            for (var i = 0; i < layout.length; i++)
              if (layout[i] != null)
                Positioned(
                  left: step * i,
                  top: 0,
                  width: faceW,
                  height: widget.height,
                  child: _fan(i, widget.builder(layout[i]!)),
                ),
          ],
        ),
      );
    }
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < layout.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          SizedBox(
            width: widget.width,
            height: widget.height,
            child: layout[i] != null
                ? _fan(i, widget.builder(layout[i]!))
                : const _EmptySlot(),
          ),
        ],
      ],
    );
  }
}

class _EmptySlot extends StatelessWidget {
  const _EmptySlot();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: const Color(0x26FFFFFF), width: 2),
        borderRadius: BorderRadius.circular(8),
      ),
    );
  }
}

/// Rangée d'un joueur (#800) : un coin à gauche, la main au centre, un coin à droite.
/// Les coins restent sur la rangée : le tapis garde toute la hauteur libre entre elles.
class ChkobbaSeatRow extends StatelessWidget {
  const ChkobbaSeatRow({
    super.key,
    required this.corner,
    required this.left,
    required this.hand,
    required this.right,
  });

  /// Largeur de chaque coin latéral.
  final double corner;
  final Widget left;
  final Widget hand;
  final Widget right;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(width: corner, child: left),
        Expanded(
          child: Center(
            child: FittedBox(fit: BoxFit.scaleDown, child: hand),
          ),
        ),
        SizedBox(width: corner, child: right),
      ],
    );
  }
}
