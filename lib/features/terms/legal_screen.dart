import 'package:material_ui/material_ui.dart';

import '../../core/i18n/app_language.dart';
import '../../core/legal/legal_texts.dart';
import '../../core/theme/comic_palette.dart';
import '../../widgets/comic/comic_panel.dart';

/// Titre d'un document légal dans la langue courante.
String legalTitle(LegalDocument doc) =>
    t(doc == LegalDocument.terms ? 'legalTerms' : 'legalPrivacy');

/// Ouvre le texte complet d'un document légal.
void openLegal(BuildContext context, LegalDocument doc) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => LegalScreen(document: doc)),
  );
}

/// Texte complet des conditions ou de la politique de confidentialité (#2229).
class LegalScreen extends StatelessWidget {
  const LegalScreen({super.key, required this.document});

  final LegalDocument document;

  @override
  Widget build(BuildContext context) {
    final language = appLanguage.value;
    return Scaffold(
      backgroundColor: ComicPalette.yellow,
      appBar: AppBar(
        backgroundColor: ComicPalette.yellow,
        foregroundColor: ComicPalette.ink,
        title: Text(legalTitle(document)),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: ComicPanel(
            padding: const EdgeInsets.all(16),
            child: SelectableText(
              legalText(document, language),
              textDirection: language == AppLanguage.ar
                  ? TextDirection.rtl
                  : TextDirection.ltr,
              style: const TextStyle(
                fontSize: 16,
                height: 1.4,
                color: ComicPalette.ink,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
