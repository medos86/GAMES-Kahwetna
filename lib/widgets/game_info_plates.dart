import 'package:material_ui/material_ui.dart';

import '../core/i18n/app_language.dart';
import '../core/strings.dart';
import '../core/theme/comic_palette.dart';
import 'comic_button.dart';
import 'result_dialog.dart';
import 'seat_info_line.dart';

/// Une plaque d'info : libellé sur bandeau de couleur, valeur dessous.
typedef InfoPlate = ({String label, String value, Color color});

/// Petites plaques BD logées dans l'en-tête ; toucher ouvre le détail.
class GameInfoPlates extends StatelessWidget {
  const GameInfoPlates({super.key, required this.plates, required this.onTap});

  final List<InfoPlate> plates;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      excludeSemantics: true,
      label: [for (final p in plates) '${p.label} : ${p.value}'].join(', '),
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [for (final p in plates) _plate(p)],
        ),
      ),
    );
  }

  Widget _plate(InfoPlate plate) {
    return Container(
      constraints: const BoxConstraints(minWidth: 48),
      margin: const EdgeInsets.symmetric(horizontal: 2),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: ComicPalette.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: ComicPalette.ink, width: 2),
      ),
      child: IntrinsicWidth(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ColoredBox(
              color: plate.color,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  plate.label,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: 'Bangers',
                    fontSize: 10,
                    letterSpacing: 0.5,
                    color: ComicPalette.white,
                  ),
                ),
              ),
            ),
            Text(
              plate.value,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Bangers',
                fontSize: 14,
                color: ComicPalette.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Détail des infos d'une partie, une ligne par donnée.
Future<void> showGameInfo(
  BuildContext context,
  List<(String, String)> lines,
) {
  return ResultDialog.show<void>(
    context,
    dismissible: true,
    builder: (dialogContext) => ResultDialog(
      title: t('infoTitle'),
      accent: ComicPalette.gold,
      children: [
        for (final (label, value) in lines)
          SeatInfoLine(label: label, value: value),
      ],
      actions: [
        ComicButton(
          label: Strings.close,
          onPressed: () => Navigator.of(dialogContext).pop(),
        ),
      ],
    ),
  );
}
