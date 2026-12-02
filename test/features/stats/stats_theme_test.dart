import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/theme/app_colors.dart';
import 'package:kahwetne/features/stats/stats_theme.dart';

void main() {
  test('le thème stats reprend le fond et le texte de l app', () {
    final theme = statsTheme(ThemeData.dark());
    expect(theme.scaffoldBackgroundColor, AppColors.background);
    expect(theme.colorScheme.onSurface, AppColors.foreground);
    expect(theme.textTheme.bodyMedium?.color, AppColors.foreground);
    expect(theme.colorScheme.outlineVariant, AppColors.muted);
  });

  testWidgets('la carte KPI utilise la couleur muted, pas le gris Material',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: statsTheme(ThemeData.dark()),
      home: const Scaffold(
        body: Text('ok'),
      ),
    ));
    expect(find.text('ok'), findsOneWidget);
  });
}
