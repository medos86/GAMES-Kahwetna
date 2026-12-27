import 'package:material_ui/material_ui.dart';

import '../../core/theme/comic_palette.dart';
import '../../widgets/comic/comic_panel.dart';

/// Groupe de réglages : titre en capitales, puis les lignes dans une case BD (#636, #2245).
class SettingsGroup extends StatelessWidget {
  const SettingsGroup({
    super.key,
    required this.title,
    required this.children,
  });

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title.toUpperCase(),
            style: const TextStyle(
              fontFamily: 'Bangers',
              fontSize: 22,
              letterSpacing: 1,
              color: ComicPalette.ink,
            ),
          ),
          const SizedBox(height: 8),
          ComicPanel(
            padding: const EdgeInsets.symmetric(vertical: 4),
            // Material transparent : l'effet de tap reste visible sur la case.
            child: Material(
              type: MaterialType.transparency,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: children,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Ligne de réglage : icône, libellé, élément à droite. Toute la ligne est tactile.
class SettingsRow extends StatelessWidget {
  const SettingsRow({
    super.key,
    required this.icon,
    required this.label,
    this.trailing,
    this.onTap,
    this.color = ComicPalette.ink,
  });

  final IconData icon;
  final String label;
  final Widget? trailing;
  final VoidCallback? onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              Icon(icon, color: color),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(fontWeight: FontWeight.w700, color: color),
                ),
              ),
              if (trailing != null) trailing!,
            ],
          ),
        ),
      ),
    );
  }
}

/// Ligne avec interrupteur, lié à un réglage sauvegardé.
class SettingsSwitchRow extends StatelessWidget {
  const SettingsSwitchRow({
    super.key,
    required this.icon,
    required this.label,
    required this.setting,
    required this.onChanged,
    this.switchKey,
  });

  final IconData icon;
  final String label;
  final ValueNotifier<bool> setting;
  final ValueChanged<bool> onChanged;
  final Key? switchKey;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: setting,
      // Libellé et interrupteur lus ensemble par le lecteur d'écran.
      builder: (context, on, _) => MergeSemantics(
        child: SettingsRow(
          icon: icon,
          label: label,
          onTap: () => onChanged(!on),
          trailing: Switch(key: switchKey, value: on, onChanged: onChanged),
        ),
      ),
    );
  }
}
