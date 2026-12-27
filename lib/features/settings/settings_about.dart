import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/i18n/app_language.dart';
import '../../core/legal/legal_texts.dart';
import '../../core/theme/comic_palette.dart';
import '../../core/update/update_links.dart';
import '../terms/legal_screen.dart';
import 'settings_rows.dart';

/// Ouvre la feuille de partage du téléphone, remplaçable en test.
typedef AppSharer = Future<void> Function(String text);

Future<void> shareText(String text) async {
  try {
    await Share.share(text);
  } catch (error) {
    debugPrint('Partage impossible : $error');
  }
}

/// Section « Aide et infos » (#2245) : textes légaux, partage et version.
class AboutSection extends StatefulWidget {
  const AboutSection({super.key, this.sharer = shareText});

  final AppSharer sharer;

  @override
  State<AboutSection> createState() => _AboutSectionState();
}

class _AboutSectionState extends State<AboutSection> {
  late final Future<PackageInfo> _info = PackageInfo.fromPlatform();

  @override
  Widget build(BuildContext context) {
    const chevron = Icon(Icons.chevron_right, color: ComicPalette.ink);
    return SettingsGroup(
      title: t('settingsAbout'),
      children: [
        for (final doc in LegalDocument.values)
          SettingsRow(
            key: Key('settings-legal-${doc.name}'),
            icon: Icons.description_outlined,
            label: legalTitle(doc),
            trailing: chevron,
            onTap: () => openLegal(context, doc),
          ),
        // La seule fiche publiée est celle du Play Store : partage sur Android.
        if (defaultTargetPlatform == TargetPlatform.android)
          SettingsRow(
            key: const Key('settings-share'),
            icon: Icons.share,
            label: t('settingsShare'),
            trailing: chevron,
            onTap: () =>
                widget.sharer('${t('settingsShareText')} $kPlayStoreUrl'),
          ),
        FutureBuilder<PackageInfo>(
          future: _info,
          builder: (context, snapshot) {
            final info = snapshot.data;
            if (info == null) return const SizedBox.shrink();
            return SettingsRow(
              icon: Icons.info_outline,
              label: t('settingsVersion'),
              trailing: Text(
                '${info.version} (${info.buildNumber})',
                key: const Key('settings-version'),
                style: const TextStyle(color: ComicPalette.ink),
              ),
            );
          },
        ),
      ],
    );
  }
}
