// Mode face à face du Ludo (#2345) : la carte du joueur d'en face est tournée, choix mémorisé.

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/i18n/app_language.dart';
import '../../core/services/feedback_settings.dart';
import '../../core/theme/comic_palette.dart';

const String ludoFaceToFaceKey = 'ludo_face_to_face';

/// Activé par défaut.
Future<bool> loadLudoFaceToFace() async {
  final prefs = await SharedPreferences.getInstance();
  return prefs.getBool(ludoFaceToFaceKey) ?? true;
}

Future<void> saveLudoFaceToFace(bool value) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setBool(ludoFaceToFaceKey, value);
}

class LudoFaceToFaceToggle extends StatelessWidget {
  const LudoFaceToFaceToggle({
    super.key,
    required this.enabled,
    required this.onTap,
  });

  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final label = t('ludoFaceToFace');
    return Semantics(
      button: true,
      toggled: enabled,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        key: const Key('ludoFaceToFaceToggle'),
        behavior: HitTestBehavior.opaque,
        onTap: () {
          selectionHaptic();
          onTap();
        },
        child: Container(
          constraints: const BoxConstraints(minWidth: 64, minHeight: 44),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: enabled ? const Color(0xFFFFD653) : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: ComicPalette.ink, width: 1.5),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.swap_vert, color: ComicPalette.ink, size: 22),
              Text(
                label,
                style: const TextStyle(
                  color: ComicPalette.ink,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
