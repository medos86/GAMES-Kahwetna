import 'package:shared_preferences/shared_preferences.dart';

/// Pseudo du joueur en ligne, stocké localement (issue #1341).

const int kPseudoMinLength = 2;
const int kPseudoMaxLength = 16;
const String kPseudoPrefsKey = 'online_pseudo';

/// Raison pour laquelle un pseudo est refusé.
enum PseudoError { empty, tooShort, tooLong }

/// Renvoie `null` si le pseudo est valide, sinon la raison du refus.
/// Les espaces en début et fin ne comptent pas.
PseudoError? validatePseudo(String raw) {
  final name = raw.trim();
  if (name.isEmpty) return PseudoError.empty;
  if (name.length < kPseudoMinLength) return PseudoError.tooShort;
  if (name.length > kPseudoMaxLength) return PseudoError.tooLong;
  return null;
}

/// Où le pseudo est conservé sur l'appareil.
abstract interface class PseudoStore {
  Future<String?> read();

  /// Lève [ArgumentError] si le pseudo n'est pas valide.
  Future<void> write(String pseudo);
}

/// Stockage réel, dans les préférences locales.
class SharedPrefsPseudoStore implements PseudoStore {
  const SharedPrefsPseudoStore();

  @override
  Future<String?> read() async {
    final prefs = await SharedPreferences.getInstance();
    final value = prefs.getString(kPseudoPrefsKey);
    if (value == null || validatePseudo(value) != null) return null;
    return value.trim();
  }

  @override
  Future<void> write(String pseudo) async {
    if (validatePseudo(pseudo) != null) {
      throw ArgumentError.value(pseudo, 'pseudo', 'pseudo invalide');
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(kPseudoPrefsKey, pseudo.trim());
  }
}
