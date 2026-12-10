import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/i18n/app_language.dart';
import 'package:kahwetne/core/i18n/translations.dart';
import 'package:kahwetne/core/strings.dart';

void main() {
  // Parité : chaque texte existe en français, en anglais ET en arabe (issues #100, #1535).
  test('chaque clé a une traduction arabe, anglaise et française', () {
    expect(arTexts.keys.toSet(), frTexts.keys.toSet());
    expect(enTexts.keys.toSet(), frTexts.keys.toSet());
  });

  test('chaque langue de AppLanguage a sa table de textes', () {
    expect(textsFor(AppLanguage.fr), same(frTexts));
    expect(textsFor(AppLanguage.en), same(enTexts));
    expect(textsFor(AppLanguage.ar), same(arTexts));
  });

  test('aucun texte vide', () {
    for (final entry in [
      ...frTexts.entries,
      ...enTexts.entries,
      ...arTexts.entries,
    ]) {
      expect(entry.value.trim(), isNotEmpty, reason: entry.key);
    }
  });

  test('chaque texte arabe contient des lettres arabes', () {
    final arabic = RegExp(r'[؀-ۿ]');
    for (final entry in arTexts.entries) {
      expect(arabic.hasMatch(entry.value), isTrue, reason: entry.key);
    }
  });

  test('t() suit la langue courante, avec repli sur le français', () {
    appLanguage.value = AppLanguage.fr;
    expect(Strings.menuStart, 'Commencer à jouer');
    appLanguage.value = AppLanguage.en;
    expect(Strings.menuStart, 'Start playing');
    appLanguage.value = AppLanguage.ar;
    expect(Strings.menuStart, 'ابدأ اللعب');
    expect(t('clé_inconnue'), 'clé_inconnue');
    appLanguage.value = AppLanguage.fr;
  });

  test('l\'arabe passe en RTL, le français en LTR', () {
    expect(isRtl(AppLanguage.ar), isTrue);
    expect(isRtl(AppLanguage.fr), isFalse);
    expect(isRtl(AppLanguage.en), isFalse);
    expect(localeOf(AppLanguage.ar).languageCode, 'ar');
  });

  test('tf remplace les paramètres {n} dans la langue courante', () {
    appLanguage.value = AppLanguage.fr;
    expect(tf('ludoPlayers', {'n': '2'}), '2 joueurs');
    appLanguage.value = AppLanguage.en;
    expect(tf('ludoPlayers', {'n': '2'}), '2 players');
    appLanguage.value = AppLanguage.ar;
    expect(tf('ludoPlayers', {'n': '2'}), '2 لاعبين');
    appLanguage.value = AppLanguage.fr;
  });
}
