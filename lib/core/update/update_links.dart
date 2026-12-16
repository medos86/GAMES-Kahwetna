import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';

/// Fiche Play Store de l'application (identifiant Android : com.kahwetne.kahwetne).
const String kPlayStoreUrl =
    'https://play.google.com/store/apps/details?id=com.kahwetne.kahwetne';

/// Ouvre la fiche Play Store. Un échec d'ouverture est ignoré.
Future<void> openUpdateStore() async {
  try {
    await launchUrl(
      Uri.parse(kPlayStoreUrl),
      mode: LaunchMode.externalApplication,
    );
  } catch (error) {
    debugPrint('Ouverture de la fiche Play Store impossible : $error');
  }
}
