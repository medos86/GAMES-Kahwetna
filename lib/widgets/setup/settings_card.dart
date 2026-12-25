import 'package:material_ui/material_ui.dart';

import '../../core/audio/sounds.dart';
import '../../core/theme/comic_palette.dart';
import '../comic/comic_panel.dart';
import '../pressable.dart';

/// Carte unique des réglages d'une partie : lignes aérées séparées par un filet.
class SettingsCard extends StatelessWidget {
  const SettingsCard({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return ComicPanel(
      radius: 16,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0)
              const ColoredBox(
                color: ComicPalette.ink,
                child: SizedBox(height: 1),
              ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: children[i],
            ),
          ],
        ],
      ),
    );
  }
}

const _labelStyle = TextStyle(
  fontFamily: 'Bangers',
  fontSize: 20,
  letterSpacing: 0.8,
  color: ComicPalette.ink,
);

/// Réglage oui / non : libellé à gauche, interrupteur à droite.
class SettingSwitchRow extends StatelessWidget {
  const SettingSwitchRow({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    required this.activeColor,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;
  final Color activeColor;

  void _toggle(bool next) {
    Sounds.play(Sfx.uiClick);
    onChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    // Le Switch exige un ancêtre Material : la carte BD n'en fournit pas.
    return Material(
      type: MaterialType.transparency,
      child: MergeSemantics(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => _toggle(!value),
          child: Row(
            children: [
              Expanded(child: Text(label, style: _labelStyle)),
              Switch(
                value: value,
                onChanged: _toggle,
                activeTrackColor: activeColor,
                activeThumbColor: ComicPalette.white,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Sélecteur compact pour 2 à 4 options exclusives.
class SegmentedToggle<T> extends StatelessWidget {
  const SegmentedToggle({
    super.key,
    required this.options,
    required this.selected,
    required this.labelOf,
    required this.onChanged,
    required this.activeColor,
    required this.activeTextColor,
  });

  final List<T> options;
  final T selected;
  final String Function(T) labelOf;
  final ValueChanged<T> onChanged;
  final Color activeColor;
  final Color activeTextColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: ComicPalette.ink, width: 2),
      ),
      child: Row(
        children: [
          for (final option in options)
            Expanded(child: _segment(option, option == selected)),
        ],
      ),
    );
  }

  Widget _segment(T option, bool active) {
    final label = labelOf(option);
    return Pressable(
      sound: Sfx.uiClick,
      semanticLabel: active ? '$label, sélectionné' : label,
      onTap: () => onChanged(option),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        constraints: const BoxConstraints(minHeight: 44),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active ? activeColor : ComicPalette.paper,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: _labelStyle.copyWith(
            color: active ? activeTextColor : ComicPalette.ink,
          ),
        ),
      ),
    );
  }
}
