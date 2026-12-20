import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/comic_palette.dart';

/// Anneau ouvert par un tap sur mon avatar (#2018) : un simple cercle doré autour de mon
/// avatar, qui reste visible (aucun fond ne le couvre). Les trois boutons BD bleus sont posés
/// à l'extérieur de l'anneau, sur un arc séparé.
class RamiHandMenu extends StatelessWidget {
  const RamiHandMenu({
    super.key,
    required this.anchor,
    required this.onDismiss,
    required this.onSort,
    required this.onLink,
    required this.onUnlink,
    required this.sortLabel,
    required this.linkLabel,
    required this.unlinkLabel,
    required this.canLink,
    required this.canUnlink,
  });

  /// Centre de l'anneau, en coordonnées du corps de l'écran (le centre de mon avatar).
  final Offset anchor;
  final VoidCallback onDismiss;
  final VoidCallback onSort;
  final VoidCallback onLink;
  final VoidCallback onUnlink;
  final String sortLabel;
  final String linkLabel;
  final String unlinkLabel;
  final bool canLink;
  final bool canUnlink;

  /// Diamètre d'un disque.
  static const double discSize = 52;

  /// Largeur d'un bouton, étiquette comprise.
  static const double buttonWidth = 84;

  /// Rayon de l'anneau qui entoure l'avatar (simple contour, sans fond).
  static const double radius = 96;

  /// Rayon de l'arc des boutons : hors de l'anneau, pour qu'ils soient détachés.
  static const double orbitRadius = radius + 60;

  /// Distance max d'un bouton (étiquette comprise) au centre : sert à borner l'ancre à l'écran.
  static const double reach = orbitRadius + 56;

  /// Angles des trois boutons (en degrés, 0 = droite, -90 = haut), répartis sur l'arc.
  static const List<double> angles = [-150, -90, -30];

  /// Centre d'un disque d'indice [index] autour de [anchor].
  static Offset discCenter(Offset anchor, int index) {
    final rad = angles[index] * math.pi / 180;
    return anchor +
        Offset(math.cos(rad) * orbitRadius, math.sin(rad) * orbitRadius);
  }

  @override
  Widget build(BuildContext context) {
    // Contour seul : pas de fond ni d'ombre, pour que mon avatar reste visible dessous.
    final ring = Positioned(
      left: anchor.dx - radius,
      top: anchor.dy - radius,
      child: IgnorePointer(
        child: Container(
          key: const Key('ramiHandMenuRing'),
          width: radius * 2,
          height: radius * 2,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: ComicPalette.gold, width: 3),
          ),
        ),
      ),
    );
    final buttons = <Widget>[
      _positioned(
        0,
        _MenuButton(
          key: const Key('ramiHandMenuSort'),
          icon: Icons.sort,
          label: sortLabel,
          enabled: true,
          onTap: onSort,
          onDone: onDismiss,
        ),
      ),
      _positioned(
        1,
        _MenuButton(
          key: const Key('ramiHandMenuLink'),
          icon: Icons.link,
          label: linkLabel,
          enabled: canLink,
          onTap: onLink,
          onDone: onDismiss,
        ),
      ),
      _positioned(
        2,
        _MenuButton(
          key: const Key('ramiHandMenuUnlink'),
          icon: Icons.link_off,
          label: unlinkLabel,
          enabled: canUnlink,
          onTap: onUnlink,
          onDone: onDismiss,
        ),
      ),
    ];
    return Stack(
      children: [
        // Fond transparent : seul le tap compte, l'écran reste visible.
        Positioned.fill(
          child: GestureDetector(
            key: const Key('ramiHandMenuScrim'),
            behavior: HitTestBehavior.opaque,
            onTap: onDismiss,
            child: const SizedBox.expand(),
          ),
        ),
        ring,
        ...buttons,
      ],
    );
  }

  Widget _positioned(int index, Widget child) {
    final center = discCenter(anchor, index);
    return Positioned(
      left: center.dx - buttonWidth / 2,
      top: center.dy - discSize / 2,
      child: SizedBox(width: buttonWidth, child: child),
    );
  }
}

class _MenuButton extends StatelessWidget {
  const _MenuButton({
    super.key,
    required this.icon,
    required this.label,
    required this.enabled,
    required this.onTap,
    required this.onDone,
  });

  final IconData icon;
  final String label;
  final bool enabled;
  final VoidCallback onTap;
  final VoidCallback onDone;

  // Bouton BD bleu : dégradé clair vers foncé, bord et ombre bleu nuit, texte blanc.
  static const _blue = [Color(0xFF4FA3FF), Color(0xFF1565D0)];
  static const _blueShadow = Color(0xFF0B3C8C);
  static const _white = Color(0xFFFFFFFF);
  static const _disabled = [Color(0xFFB8C2CC), Color(0xFF8A96A3)];

  void _press() {
    onTap();
    onDone();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      onTap: enabled ? _press : null,
      child: ExcludeSemantics(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: enabled ? _press : null,
          child: Opacity(
            opacity: enabled ? 1 : 0.5,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: RamiHandMenu.discSize,
                  height: RamiHandMenu.discSize,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: enabled ? _blue : _disabled,
                    ),
                    border: Border.all(color: _blueShadow, width: 3),
                    boxShadow: const [
                      BoxShadow(
                        color: _blueShadow,
                        offset: Offset(0, 4),
                        blurRadius: 0,
                      ),
                    ],
                  ),
                  child: Icon(icon, color: _white, size: 24),
                ),
                const SizedBox(height: 4),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    // Titre BD (Bangers), écriture blanche sur le bleu.
                    fontFamily: 'Bangers',
                    fontSize: 16,
                    letterSpacing: 0.8,
                    fontWeight: FontWeight.w800,
                    color: _white,
                    shadows: [
                      Shadow(color: _blueShadow, offset: Offset(1, 1)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
