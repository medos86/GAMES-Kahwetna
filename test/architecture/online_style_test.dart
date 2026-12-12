import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Garde-fou de l'écran en ligne (#1636) : les couleurs viennent de
/// `GameStyle.current` (pas de `ComicPalette` en dur) et le texte n'est
/// jamais forcé en LTR, pour que l'arabe garde sa mise en page.
void main() {
  const onlineFiles = [
    'lib/features/menu/online/online_play_screen.dart',
    'lib/features/menu/online/chkobba_table_cards.dart',
  ];

  for (final path in onlineFiles) {
    test('$path n\'utilise pas ComicPalette', () {
      expect(
        File(path).readAsStringSync(),
        isNot(contains('ComicPalette')),
      );
    });

    test('$path ne force pas le LTR', () {
      final source = File(path).readAsStringSync();
      expect(source, isNot(contains('Directionality')));
      expect(source, isNot(contains('TextDirection.ltr')));
    });
  }
}
