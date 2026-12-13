import 'dart:math';

/// Code d'ami (issue #1736). Alphabet sans caractères ambigus (0/O, 1/I), comme les codes de salle.
const String kFriendCodeAlphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
const int kFriendCodeLength = 6;

/// Met en majuscules et retire les espaces, comme ce que le joueur tape.
String normalizeFriendCode(String raw) => raw.trim().toUpperCase();

/// Vrai si [raw] est un code d'ami bien formé, après normalisation.
bool isValidFriendCode(String raw) {
  final code = normalizeFriendCode(raw);
  if (code.length != kFriendCodeLength) return false;
  return code.split('').every((char) => kFriendCodeAlphabet.contains(char));
}

/// Tire un code d'ami au hasard. [random] est injectable pour les tests.
String generateFriendCode({Random? random}) {
  final rng = random ?? Random.secure();
  return List.generate(
    kFriendCodeLength,
    (_) => kFriendCodeAlphabet[rng.nextInt(kFriendCodeAlphabet.length)],
  ).join();
}
