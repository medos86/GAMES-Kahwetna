import 'package:shared_preferences/shared_preferences.dart';

/// Version des conditions. À augmenter quand le texte change : il est alors
/// redemandé au joueur.
const int kTermsVersion = 1;

/// Acceptation des conditions d'utilisation (issue #2229), conservée sur l'appareil.
class TermsService {
  TermsService({DateTime Function()? now}) : _now = now ?? DateTime.now;

  /// Instance partagée par toute l'application.
  static final TermsService instance = TermsService();

  static const String versionKey = 'kahwetne-terms-version';
  static const String dateKey = 'kahwetne-terms-date';

  final DateTime Function() _now;
  bool _accepted = false;

  /// `true` si la version en vigueur a été acceptée.
  bool get accepted => _accepted;

  /// Relit l'acceptation. À appeler une fois au démarrage.
  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _accepted = (prefs.getInt(versionKey) ?? 0) >= kTermsVersion;
  }

  /// Enregistre l'acceptation de la version en vigueur, avec sa date.
  Future<void> accept() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(versionKey, kTermsVersion);
    await prefs.setString(dateKey, _now().toUtc().toIso8601String());
    _accepted = true;
  }
}
