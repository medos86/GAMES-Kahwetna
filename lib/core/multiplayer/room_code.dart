import 'dart:math';

/// Code de salle court (issue #1343). L'alphabet exclut les caractères ambigus (0/O, 1/I).
const String kRoomCodeAlphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
const int kRoomCodeMinLength = 4;
const int kRoomCodeMaxLength = 6;
const int kRoomCodeDefaultLength = 5;

/// Met en majuscules et retire les espaces, comme ce que le joueur tape.
String normalizeRoomCode(String raw) => raw.trim().toUpperCase();

/// Vrai si [raw] est un code bien formé, après normalisation.
bool isValidRoomCode(String raw) {
  final code = normalizeRoomCode(raw);
  if (code.length < kRoomCodeMinLength || code.length > kRoomCodeMaxLength) {
    return false;
  }
  return code.split('').every((char) => kRoomCodeAlphabet.contains(char));
}

/// Tire un code au hasard. [random] est injectable pour les tests.
String generateRoomCode({
  Random? random,
  int length = kRoomCodeDefaultLength,
}) {
  assert(length >= kRoomCodeMinLength && length <= kRoomCodeMaxLength);
  final rng = random ?? Random.secure();
  final chars = List.generate(
    length,
    (_) => kRoomCodeAlphabet[rng.nextInt(kRoomCodeAlphabet.length)],
  );
  return chars.join();
}
