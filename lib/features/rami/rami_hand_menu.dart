import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/comic_palette.dart';

/// Délai d'appui sur la main avant l'ouverture du menu (#2018) : assez long pour ne pas
/// l'ouvrir pendant une pose rapide, assez court pour rester réactif.
const Duration ramiHandHoldDelay = Duration(milliseconds: 1000);

/// Anneau ouvert par un appui long sur la main (#2018) : un grand cercle posé sur mon avatar,
/// avec trois boutons BD sur sa circonférence, même style que le bouton Annuler.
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

  /// Rayon de l'anneau : les boutons sont posés sur sa circonférence.
  static const double radius = 96;

  /// Angles des trois boutons (en degrés, 0 = droite, -90 = haut), répartis sur l'anneau.
  static const List<double> angles = [-150, -90, -30];

  /// Centre d'un disque d'indice [index] autour de [anchor].
  static Offset discCenter(Offset anchor, int index) {
    final rad = angles[index] * math.pi / 180;
    return anchor + Offset(math.cos(rad) * radius, math.sin(rad) * radius);
  }

  @override
  Widget build(BuildContext context) {
    final ring = Positioned(
      left: anchor.dx - radius,
      top: anchor.dy - radius,
      child: IgnorePointer(
        child: Container(
          width: radius * 2,
          height: radius * 2,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: ComicPalette.ink.withValues(alpha: 0.55),
            border: Border.all(color: ComicPalette.gold, width: 3),
            boxShadow: const [
              BoxShadow(
                color: ComicPalette.ink,
                offset: Offset(0, 4),
                blurRadius: 0,
              ),
            ],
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
        Positioned.fill(
          child: GestureDetector(
            key: const Key('ramiHandMenuScrim'),
            behavior: HitTestBehavior.opaque,
            onTap: onDismiss,
            child: ColoredBox(color: ComicPalette.ink.withValues(alpha: 0.35)),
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

  // Couleurs des boutons ComicButton (variantes primary et neutral).
  static const _primary = [Color(0xFFFFE16B), Color(0xFFFFB43C)];
  static const _primaryShadow = Color(0xFFAE7131);
  static const _primaryText = Color(0xFF3D351F);
  static const _neutral = [Color(0xFFFFFFFF), Color(0xFFF1F5F9)];
  static const _neutralShadow = Color(0xFF15264D);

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
            opacity: enabled ? 1 : 0.45,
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
                      colors: enabled ? _primary : _neutral,
                    ),
                    border: Border.all(
                      color: enabled ? _primaryShadow : _neutralShadow,
                      width: 3,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: enabled ? _primaryShadow : _neutralShadow,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Icon(
                    icon,
                    color: enabled ? _primaryText : _neutralShadow,
                    size: 24,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    // Titre BD (Bangers), comme les boutons ComicButton.
                    fontFamily: 'Bangers',
                    fontSize: 16,
                    letterSpacing: 0.8,
                    fontWeight: FontWeight.w800,
                    color: enabled ? _primaryText : ComicPalette.white,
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
