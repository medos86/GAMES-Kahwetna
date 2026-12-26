import 'package:material_ui/material_ui.dart';

import '../../core/app/app_identity.dart';
import '../../core/i18n/app_language.dart';
import '../../core/legal/legal_texts.dart';
import '../../core/services/terms_service.dart';
import '../../core/theme/comic_palette.dart';
import '../../widgets/comic/comic_panel.dart';
import '../../widgets/comic_button.dart';
import 'legal_screen.dart';

/// Charte à cocher au premier lancement (issue #2229).
///
/// La case est vide au départ ; « Continuer » reste inactif tant qu'elle n'est
/// pas cochée. La langue peut être changée avant d'accepter.
class TermsScreen extends StatefulWidget {
  const TermsScreen({super.key, required this.onAccept});

  final VoidCallback onAccept;

  @override
  State<TermsScreen> createState() => _TermsScreenState();
}

class _TermsScreenState extends State<TermsScreen> {
  bool _checked = false;

  static const TextStyle _body = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w700,
    color: ComicPalette.ink,
  );

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppLanguage>(
      valueListenable: appLanguage,
      builder: (context, language, _) => Scaffold(
        backgroundColor: ComicPalette.yellow,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: ComicPanel(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: _content(context, language),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _content(BuildContext context, AppLanguage language) {
    final direction =
        language == AppLanguage.ar ? TextDirection.rtl : TextDirection.ltr;
    return [
      const Text(
        kAppName,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontFamily: 'Bangers',
          fontSize: 40,
          color: ComicPalette.ink,
        ),
      ),
      Wrap(
        alignment: WrapAlignment.center,
        children: [
          for (final (value, key) in const [
            (AppLanguage.fr, 'langFrench'),
            (AppLanguage.en, 'langEnglish'),
            (AppLanguage.ar, 'langArabic'),
          ])
            TextButton(
              key: Key('terms-lang-${value.name}'),
              onPressed: () => setLanguage(value),
              child: Text(
                t(key),
                style: _body.copyWith(
                  decoration:
                      value == language ? TextDecoration.underline : null,
                ),
              ),
            ),
        ],
      ),
      const SizedBox(height: 8),
      for (final key in const [
        'termsRuleFair',
        'termsRuleRespect',
        'termsRuleCoins',
      ])
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(t(key), textDirection: direction, style: _body),
        ),
      for (final doc in LegalDocument.values)
        TextButton(
          key: Key('terms-open-${doc.name}'),
          onPressed: () => openLegal(context, doc),
          child: Text(
            legalTitle(doc),
            style: _body.copyWith(decoration: TextDecoration.underline),
          ),
        ),
      // Toute la ligne est cliquable, pas seulement la case.
      Material(
        type: MaterialType.transparency,
        child: CheckboxListTile(
          key: const Key('terms-check'),
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          activeColor: ComicPalette.ink,
          value: _checked,
          onChanged: (value) => setState(() => _checked = value ?? false),
          title: Text(t('termsCheck'), textDirection: direction, style: _body),
        ),
      ),
      const SizedBox(height: 12),
      ComicButton(
        key: const Key('terms-continue'),
        label: t('termsContinue'),
        onPressed: _checked ? widget.onAccept : null,
      ),
    ];
  }
}

/// Affiche la charte tant qu'elle n'a pas été acceptée, puis [next].
class TermsGate extends StatefulWidget {
  const TermsGate({super.key, required this.next, this.onAccepted});

  final Widget next;

  /// Appelé une fois, juste après l'acceptation (services en ligne et pubs).
  final VoidCallback? onAccepted;

  @override
  State<TermsGate> createState() => _TermsGateState();
}

class _TermsGateState extends State<TermsGate> {
  Future<void> _accept() async {
    if (TermsService.instance.accepted) return;
    await TermsService.instance.accept();
    widget.onAccepted?.call();
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    if (TermsService.instance.accepted) return widget.next;
    return TermsScreen(onAccept: _accept);
  }
}
