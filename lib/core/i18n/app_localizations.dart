import 'package:flutter/material.dart';

/// Délégués de localisation de l'app (issue #1436).
///
/// Obligatoires pour que les `TextField` fonctionnent : sans eux, Flutter lève
/// « No MaterialLocalizations found » et l'écran affiche une case grise en version release.
const List<LocalizationsDelegate<dynamic>> kAppLocalizationsDelegates = [
  DefaultMaterialLocalizations.delegate,
  DefaultWidgetsLocalizations.delegate,
];
