import 'dart:math';

/// Tag à 4 chiffres affiché à côté du pseudo, pour distinguer deux homonymes.
const int kPseudoTagLength = 4;

/// Tire un tag au hasard, de « 0000 » à « 9999 ». [random] est injectable.
String generatePseudoTag({Random? random}) {
  final rng = random ?? Random.secure();
  return rng.nextInt(10000).toString().padLeft(kPseudoTagLength, '0');
}

/// Identifiant de réservation d'une paire pseudo + tag, insensible à la casse
/// (les pseudos s'affichent en majuscules).
String pseudoTagKey(String name, String tag) =>
    '${name.trim().toLowerCase()}#$tag';
