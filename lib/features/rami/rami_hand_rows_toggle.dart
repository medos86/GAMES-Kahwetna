// Toggle de la main Rami (#2211) : une ou deux rangées, choix mémorisé.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/strings.dart';
import '../../core/theme/comic_palette.dart';
import 'rami_hand_speed_dial.dart';

const String ramiTwoRowsKey = 'rami_hand_two_rows';

/// Deux rangées par défaut.
Future<bool> loadRamiTwoRows() async {
  final prefs = await SharedPreferences.getInstance();
  return prefs.getBool(ramiTwoRowsKey) ?? true;
}

Future<void> saveRamiTwoRows(bool value) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setBool(ramiTwoRowsKey, value);
}

class RamiHandRowsToggle extends StatelessWidget {
  const RamiHandRowsToggle({
    super.key,
    required this.twoRows,
    required this.onTap,
  });

  final bool twoRows;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final label = twoRows ? Strings.ramiHandOneRow : Strings.ramiHandTwoRows;
    return Semantics(
      button: true,
      label: label,
      child: Tooltip(
        message: label,
        child: GestureDetector(
          key: const Key('ramiRowsToggle'),
          behavior: HitTestBehavior.opaque,
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          child: Container(
            width: RamiHandSpeedDial.fabSize,
            height: RamiHandSpeedDial.fabSize,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xE6FFF8E7),
              border: Border.all(color: ComicPalette.ink, width: 1.5),
            ),
            // L'icône montre la disposition obtenue en touchant.
            child: Icon(
              twoRows ? Icons.horizontal_rule : Icons.density_large,
              color: ComicPalette.ink,
              size: 20,
            ),
          ),
        ),
      ),
    );
  }
}
