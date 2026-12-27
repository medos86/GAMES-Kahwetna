import 'package:material_ui/material_ui.dart';

/// Repart de zéro après suppression du compte. Branché par `main`.
void Function()? onFreshStart;

/// Remplace toutes les pages par [screen] : aucun état de l'ancien compte ne reste.
void replaceAllRoutes(NavigatorState navigator, WidgetBuilder screen) {
  navigator.pushAndRemoveUntil(
    MaterialPageRoute<void>(builder: screen),
    (_) => false,
  );
}
