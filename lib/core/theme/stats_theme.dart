import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Thème du dashboard : fond navy, texte clair et accents jaune/teal de l'app.
/// Évite le gris Material par défaut, qui rendait les cartes et les graphiques
/// illisibles (#1244, correctif de contraste).
ThemeData statsTheme(ThemeData base) {
  final scheme = base.colorScheme.copyWith(
    surface: AppColors.background,
    onSurface: AppColors.foreground,
    surfaceContainerHighest: AppColors.muted,
    outlineVariant: AppColors.muted,
    primary: AppColors.primary,
    onPrimary: AppColors.primaryForeground,
    secondary: AppColors.secondary,
    onSecondary: AppColors.secondaryForeground,
    onSurfaceVariant: AppColors.mutedForeground,
  );
  return base.copyWith(
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.background,
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.background,
      foregroundColor: AppColors.foreground,
      elevation: 0,
    ),
    textTheme: base.textTheme.apply(
      bodyColor: AppColors.foreground,
      displayColor: AppColors.foreground,
    ),
  );
}
