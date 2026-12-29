import 'package:material_ui/material_ui.dart';

import '../../core/i18n/app_language.dart';
import '../../core/services/card_animations.dart';
import '../../core/services/feedback_settings.dart';
import '../../core/services/reaction_stickers.dart';
import '../../core/theme/comic_palette.dart';
import '../../core/theme/game_style.dart';
import '../../widgets/comic/comic_back_leading.dart';
import '../../widgets/comic/halftone_overlay.dart';
import 'account_deletion.dart';
import 'profile_section.dart';
import 'settings_about.dart';
import 'settings_rows.dart';

/// Écran Paramètres (issue #116). Accessible depuis le bouton Configuration du menu principal.
/// Le choix est sauvegardé et appliqué tout de suite.
///
/// Réglages regroupés par thème (#636, #2245) : Profil, Son, Affichage, Aide, Compte.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Mise en page en LTR même en arabe (#241) : les réglages gardent leur place d'une langue à l'autre.
    return ValueListenableBuilder<AppLanguage>(
      valueListenable: appLanguage,
      builder: (context, language, _) => Directionality(
        textDirection: TextDirection.ltr,
        // Style BD aligné sur l'écran Amis (#2139) : dégradé bleu tunisien vers cyan,
        // trame de points et titre Bangers.
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: GameStyle.current.levelGradient,
            ),
          ),
          child: Scaffold(
            backgroundColor: ComicPalette.transparent,
            appBar: AppBar(
              backgroundColor: ComicPalette.transparent,
              foregroundColor: ComicPalette.ink,
              elevation: 0,
              leading: const ComicBackLeading(),
              leadingWidth: 170,
              title: Text(
                t('settingsTitle'),
                key: const Key('settings-title'),
                style: const TextStyle(
                  fontFamily: 'Bangers',
                  fontSize: 30,
                  letterSpacing: 1,
                  color: ComicPalette.ink,
                ),
              ),
            ),
            body: HalftoneBackground(
              child: SafeArea(
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    // Profil en tête des réglages (#547) : pseudo et avatar.
                    SettingsGroup(
                      title: t('profileSection'),
                      children: const [
                        Padding(
                          padding: EdgeInsets.all(12),
                          child: ProfileSection(showTitle: false),
                        ),
                      ],
                    ),
                    SettingsGroup(
                      title: t('settingsAudio'),
                      children: [
                        SettingsSwitchRow(
                          icon: Icons.volume_up,
                          label: t('settingsSound'),
                          setting: soundEnabled,
                          onChanged: setSoundEnabled,
                          switchKey: const Key('settings-sound'),
                        ),
                        SettingsSwitchRow(
                          icon: Icons.vibration,
                          label: t('settingsVibration'),
                          setting: vibrationEnabled,
                          onChanged: setVibrationEnabled,
                          switchKey: const Key('settings-vibration'),
                        ),
                      ],
                    ),
                    SettingsGroup(
                      title: t('settingsDisplay'),
                      children: [
                        // Animations de cartes (#224) : activées par défaut (#900).
                        SettingsSwitchRow(
                          icon: Icons.style,
                          label: t('settingsCardAnimations'),
                          setting: cardAnimations,
                          onChanged: setCardAnimations,
                        ),
                        // Réactions BD à côté des avatars (#762) : activées par défaut.
                        SettingsSwitchRow(
                          icon: Icons.emoji_emotions_outlined,
                          label: t('settingsReactionStickers'),
                          setting: reactionStickers,
                          onChanged: setReactionStickers,
                        ),
                        SettingsSwitchRow(
                          icon: Icons.lightbulb_outline,
                          label: t('settingsBoardLights'),
                          setting: boardLights,
                          onChanged: setBoardLights,
                          switchKey: const Key('settings-board-lights'),
                        ),
                        SettingsRow(
                          icon: Icons.language,
                          label: t('settingsLanguage'),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                          child: _LanguagePicker(language: language),
                        ),
                      ],
                    ),
                    const AboutSection(),
                    // Compte en dernier : action rare et définitive.
                    SettingsGroup(
                      title: t('settingsAccount'),
                      children: [
                        SettingsRow(
                          key: const Key('delete-account'),
                          icon: Icons.delete_outline,
                          label: t('settingsDeleteAccount'),
                          color: ComicPalette.dangerRed,
                          onTap: () => confirmAndDeleteAccount(context),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Choix de la langue, sur toute la largeur.
class _LanguagePicker extends StatelessWidget {
  const _LanguagePicker({required this.language});

  final AppLanguage language;

  @override
  Widget build(BuildContext context) {
    return SegmentedButton<AppLanguage>(
      showSelectedIcon: false,
      style: SegmentedButton.styleFrom(
        backgroundColor: ComicPalette.paper,
        foregroundColor: ComicPalette.ink,
        selectedBackgroundColor: ComicPalette.yellow,
        selectedForegroundColor: ComicPalette.ink,
        side: const BorderSide(color: ComicPalette.ink, width: 2),
        textStyle: const TextStyle(fontWeight: FontWeight.w900),
      ),
      segments: [
        ButtonSegment(value: AppLanguage.fr, label: Text(t('langFrench'))),
        ButtonSegment(value: AppLanguage.en, label: Text(t('langEnglish'))),
        ButtonSegment(value: AppLanguage.ar, label: Text(t('langArabic'))),
      ],
      selected: {language},
      onSelectionChanged: (selection) => setLanguage(selection.first),
    );
  }
}
