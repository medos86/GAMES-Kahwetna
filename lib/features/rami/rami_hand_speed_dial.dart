// Menu d'actions de la main Rami (#2070) : un petit bouton en bas à droite du tapis qui
// déroule Trier, Lier et Délier en colonne. Remplace l'anneau circulaire autour de l'avatar.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/comic_palette.dart';

class RamiHandSpeedDial extends StatefulWidget {
  const RamiHandSpeedDial({
    super.key,
    required this.tooltip,
    required this.onSort,
    required this.onLink,
    required this.onUnlink,
    required this.sortLabel,
    required this.linkLabel,
    required this.unlinkLabel,
    required this.canLink,
    required this.canUnlink,
  });

  /// Infobulle et libellé d'accessibilité du bouton principal.
  final String tooltip;
  final VoidCallback onSort;
  final VoidCallback onLink;
  final VoidCallback onUnlink;
  final String sortLabel;
  final String linkLabel;
  final String unlinkLabel;
  final bool canLink;
  final bool canUnlink;

  /// Diamètre du bouton principal.
  static const double fabSize = 52;

  /// Marge entre le bouton et le bord bas-droit du tapis.
  static const double margin = 10;

  @override
  State<RamiHandSpeedDial> createState() => _RamiHandSpeedDialState();
}

class _RamiHandSpeedDialState extends State<RamiHandSpeedDial> {
  // Bleu BD, comme les boutons d'action de la table.
  static const _blue = [Color(0xFF4FA3FF), Color(0xFF1565D0)];
  static const _blueShadow = Color(0xFF0B3C8C);
  static const _white = Color(0xFFFFFFFF);

  bool _open = false;

  void _toggle() {
    HapticFeedback.selectionClick();
    setState(() => _open = !_open);
  }

  void _close() {
    if (_open) setState(() => _open = false);
  }

  void _run(VoidCallback action) {
    _close();
    action();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Toucher le tapis hors du menu le referme sans agir.
        if (_open)
          Positioned.fill(
            child: GestureDetector(
              key: const Key('ramiSpeedDialScrim'),
              behavior: HitTestBehavior.opaque,
              onTap: _close,
              child: const SizedBox.expand(),
            ),
          ),
        Positioned(
          right: RamiHandSpeedDial.margin,
          bottom: RamiHandSpeedDial.margin,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (_open) ...[
                _item(
                  const Key('ramiSpeedDialSort'),
                  Icons.sort,
                  widget.sortLabel,
                  true,
                  () => _run(widget.onSort),
                ),
                const SizedBox(height: 8),
                _item(
                  const Key('ramiSpeedDialLink'),
                  Icons.link,
                  widget.linkLabel,
                  widget.canLink,
                  () => _run(widget.onLink),
                ),
                const SizedBox(height: 8),
                _item(
                  const Key('ramiSpeedDialUnlink'),
                  Icons.link_off,
                  widget.unlinkLabel,
                  widget.canUnlink,
                  () => _run(widget.onUnlink),
                ),
                const SizedBox(height: 10),
              ],
              _fab(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _fab() {
    return Semantics(
      button: true,
      label: widget.tooltip,
      child: Tooltip(
        message: widget.tooltip,
        child: GestureDetector(
          key: const Key('ramiSpeedDialFab'),
          behavior: HitTestBehavior.opaque,
          onTap: _toggle,
          child: Container(
            width: RamiHandSpeedDial.fabSize,
            height: RamiHandSpeedDial.fabSize,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: _blue,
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
            child: Icon(
              _open ? Icons.close : Icons.more_horiz,
              color: _white,
              size: 26,
            ),
          ),
        ),
      ),
    );
  }

  /// Une action : pastille papier avec le libellé, puis un petit disque bleu à icône.
  Widget _item(
    Key key,
    IconData icon,
    String label,
    bool enabled,
    VoidCallback onTap,
  ) {
    return Semantics(
      key: key,
      button: true,
      enabled: enabled,
      label: label,
      child: Opacity(
        opacity: enabled ? 1 : 0.5,
        child: Material(
          color: ComicPalette.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(22),
            onTap: enabled ? onTap : null,
            child: Container(
              padding: const EdgeInsets.fromLTRB(12, 4, 4, 4),
              decoration: BoxDecoration(
                color: ComicPalette.paper,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: ComicPalette.ink, width: 2),
                boxShadow: const [
                  BoxShadow(
                    color: ComicPalette.ink,
                    offset: Offset(0, 3),
                    blurRadius: 0,
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ExcludeSemantics(
                    child: Text(
                      label,
                      style: const TextStyle(
                        fontFamily: 'Bangers',
                        fontSize: 16,
                        letterSpacing: 0.8,
                        color: ComicPalette.ink,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    width: 36,
                    height: 36,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: _blue,
                      ),
                      border: Border.all(color: _blueShadow, width: 2),
                    ),
                    child: Icon(
                      icon,
                      color: enabled ? _white : const Color(0xFFB8C2CC),
                      size: 18,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
