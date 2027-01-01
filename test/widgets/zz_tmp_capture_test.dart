import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/menu/menu_models.dart';
import 'package:kahwetne/core/services/card_animations.dart';
import 'package:kahwetne/features/domino/domino_screen.dart';
import 'package:kahwetne/features/rami/rami_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  for (final (name, screen) in <(String, Widget)>[
    ('domino', const DominoScreen(difficulty: Difficulty.facile, targetScore: 50)),
    ('rami', const RamiScreen(difficulty: Difficulty.facile, targetScore: 100)),
  ]) {
    testWidgets('cap $name', (tester) async {
      SharedPreferences.setMockInitialValues({});
      cardAnimations.value = false;
      await tester.runAsync(() async {
        final manifest = jsonDecode(await rootBundle.loadString('FontManifest.json')) as List;
        for (final f in manifest) {
          final loader = FontLoader(f['family'] as String);
          for (final a in f['fonts'] as List) {
            loader.addFont(rootBundle.load(a['asset'] as String));
          }
          await loader.load();
        }
      });
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1;
      final key = GlobalKey();
      await tester.pumpWidget(RepaintBoundary(key: key, child: MaterialApp(theme: ThemeData(fontFamily: 'Nunito'), home: screen)));
      for (var i = 0; i < 12; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
        await tester.pump(const Duration(milliseconds: 500));
      }
      await tester.runAsync(() async {
        final image = await (key.currentContext!.findRenderObject()! as RenderRepaintBoundary).toImage();
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        stdout.writeln('CAP:$name:${base64Encode(data!.buffer.asUint8List())}');
      });
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 10));
    });
  }
}
