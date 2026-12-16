import 'package:material_ui/material_ui.dart';

import '../../core/theme/comic_palette.dart';

import '../../widgets/game_rays_background.dart';
import '../../widgets/game_safe_area.dart';
import '../../core/strings.dart';
import '../../core/i18n/app_language.dart';

const _inkColor = Color(0xFF78350F);
const _purpleColor = Color(0xFF7E22CE);

/// Une section des règles (Rules.tsx). Le texte est repris tel quel ; « ** » encadre le gras.
typedef _RuleSection = ({String title, String? paragraph, List<String> items});

List<_RuleSection> _chkobbaRules() {
  return [
    (
      title: t('chkRuleGameTitle'),
      paragraph: t('chkRuleGameText'),
      items: [],
    ),
    (
      title: t('chkRuleGoalTitle'),
      paragraph: t('chkRuleGoalText'),
      items: [],
    ),
    (
      title: t('chkRuleDealTitle'),
      paragraph: null,
      items: [
        t('chkRuleDeal1'),
        t('chkRuleDeal2'),
        t('chkRuleDeal3'),
      ],
    ),
    (
      title: t('chkRulePlayTitle'),
      paragraph: null,
      items: [
        t('chkRulePlay1'),
        t('chkRulePlay2'),
        t('chkRulePlay3'),
        t('chkRulePlay4'),
        t('chkRulePlay5'),
        t('chkRulePlay6'),
        Strings.chkobbaRuleHaya,
      ],
    ),
    (
      title: t('chkRulePointsTitle'),
      paragraph: null,
      items: [
        t('chkRulePts1'),
        t('chkRulePts2'),
        t('chkRulePts3'),
        t('chkRulePts4'),
        t('chkRulePts5'),
      ],
    ),
    (
      title: t('chkRuleValuesTitle'),
      paragraph: t('chkRuleValues'),
      items: [],
    ),
  ];
}

/// Règles de la Chkobba (Rules.tsx), ouvertes depuis l'écran de jeu.
class ChkobbaRulesScreen extends StatelessWidget {
  const ChkobbaRulesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1,
      child: Scaffold(
        backgroundColor: ComicPalette.tableWood,
        body: Stack(
          children: [
            const Positioned.fill(
              child: GameRaysBackground(gameName: 'Chkobba'),
            ),
            GameSafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 640),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Align(
                          alignment: Alignment.centerLeft,
                          child: _BackButton(
                            onTap: () => Navigator.of(context).pop(),
                          ),
                        ),
                        const SizedBox(height: 12),
                        const _TitleCard(),
                        const SizedBox(height: 16),
                        _SectionsCard(sections: _chkobbaRules()),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BackButton extends StatelessWidget {
  const _BackButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.black, width: 3),
        boxShadow: const [BoxShadow(color: Colors.black, offset: Offset(0, 5))],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.arrow_back, size: 18, color: _purpleColor),
                SizedBox(width: 8),
                Text(
                  Strings.backToMenuChkobba,
                  style: TextStyle(
                    color: _purpleColor,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TitleCard extends StatelessWidget {
  const _TitleCard();

  @override
  Widget build(BuildContext context) {
    // Contour noir en huit directions, comme le text-shadow du source.
    const outline = [
      Shadow(color: Colors.black, offset: Offset(4, 4)),
      Shadow(color: Colors.black, offset: Offset(-2, -2)),
      Shadow(color: Colors.black, offset: Offset(2, -2)),
      Shadow(color: Colors.black, offset: Offset(-2, 2)),
      Shadow(color: Colors.black, offset: Offset(2, 2)),
    ];
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFACC15), Color(0xFFFBBF24), Color(0xFFFB923C)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.black, width: 6),
        boxShadow: const [
          BoxShadow(color: Colors.black, offset: Offset(0, 10)),
        ],
      ),
      child: Text(
        Strings.rulesTitleChkobba,
        textAlign: TextAlign.center,
        style: TextStyle(
          color: Colors.white,
          fontSize: 30,
          fontWeight: FontWeight.w900,
          height: 1.15,
          shadows: outline,
        ),
      ),
    );
  }
}

class _SectionsCard extends StatelessWidget {
  const _SectionsCard({required this.sections});

  final List<_RuleSection> sections;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.black, width: 3),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < sections.length; i++) ...[
            if (i > 0) const SizedBox(height: 18),
            _Section(section: sections[i]),
          ],
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.section});

  final _RuleSection section;

  @override
  Widget build(BuildContext context) {
    const body = TextStyle(color: _inkColor, fontSize: 15, height: 1.4);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          section.title,
          style: const TextStyle(
            color: _inkColor,
            fontSize: 21,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 6),
        if (section.paragraph != null) Text(section.paragraph!, style: body),
        for (final item in section.items)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(left: 4, right: 8),
                  child: Text('•', style: body),
                ),
                Expanded(
                  child: _RichLine(text: item, style: body),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Texte avec gras entre « ** ». Les segments impairs sont en gras.
class _RichLine extends StatelessWidget {
  const _RichLine({required this.text, required this.style});

  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final parts = text.split('**');
    return Text.rich(
      TextSpan(
        style: style,
        children: [
          for (var i = 0; i < parts.length; i++)
            TextSpan(
              text: parts[i],
              style:
                  i.isOdd ? const TextStyle(fontWeight: FontWeight.w900) : null,
            ),
        ],
      ),
    );
  }
}
