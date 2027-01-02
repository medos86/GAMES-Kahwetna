// Aléa reproductible (#2362). `Random(seed)` de Dart ne garantit pas la même suite
// d'une version du SDK à l'autre : les parties en ligne ont besoin de la même donne
// sur tous les appareils. Algorithme sfc32 (additions et décalages seuls, exact aussi
// sur le web). Dart pur.

import 'common.dart';

const _mask = 0xFFFFFFFF;

/// Tirage dans [0, 1[ entièrement déterminé par [seed] (positif ou nul) et [salt]
/// (numéro de manche, usage du tirage...).
RandomDouble seededRandom(int seed, [List<int> salt = const []]) {
  var a = 0x9E3779B9;
  var b = 0x243F6A88;
  var c = 0xB7E15162;
  var d = 1;

  int next() {
    final t = (a + b + d) & _mask;
    d = (d + 1) & _mask;
    a = (b ^ (b >> 9)) & _mask;
    b = (c + ((c << 3) & _mask)) & _mask;
    final rotated = (((c << 21) & _mask) | (c >> 11)) & _mask;
    c = (rotated + t) & _mask;
    return t;
  }

  void absorb(int value) {
    a = (a + (value & _mask)) & _mask;
    for (var i = 0; i < 12; i++) {
      next();
    }
  }

  absorb(seed % 0x100000000);
  absorb(seed ~/ 0x100000000);
  for (final part in salt) {
    absorb(part);
  }
  return () => next() / 4294967296.0;
}
