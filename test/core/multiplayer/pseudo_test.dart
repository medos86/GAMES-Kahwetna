import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/pseudo.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Pseudo : validation (#1341)', () {
    test('vide ou seulement des espaces : refusé', () {
      expect(validatePseudo(''), PseudoError.empty);
      expect(validatePseudo('   '), PseudoError.empty);
    });

    test('un seul caractère : trop court', () {
      expect(validatePseudo('a'), PseudoError.tooShort);
      expect(validatePseudo(' a '), PseudoError.tooShort);
    });

    test('longueur limite : 2 et 16 acceptés, 17 refusé', () {
      expect(validatePseudo('ab'), isNull);
      expect(validatePseudo('a' * kPseudoMaxLength), isNull);
      expect(validatePseudo('a' * (kPseudoMaxLength + 1)), PseudoError.tooLong);
    });

    test('les espaces autour ne comptent pas dans la longueur', () {
      expect(validatePseudo('  ${'a' * kPseudoMaxLength}  '), isNull);
    });
  });

  group('Pseudo : stockage local (#1341)', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('aucun pseudo enregistré : rien à lire', () async {
      expect(await const SharedPrefsPseudoStore().read(), isNull);
    });

    test('aller-retour : le pseudo est relu sans espaces', () async {
      const store = SharedPrefsPseudoStore();
      await store.write('  Karim  ');
      expect(await store.read(), 'Karim');
    });

    test('écriture d\'un pseudo invalide : refusée', () async {
      const store = SharedPrefsPseudoStore();
      expect(() => store.write('x'), throwsArgumentError);
      expect(await store.read(), isNull);
    });

    test('valeur invalide déjà stockée : ignorée à la lecture', () async {
      SharedPreferences.setMockInitialValues({kPseudoPrefsKey: 'x'});
      expect(await const SharedPrefsPseudoStore().read(), isNull);
    });
  });
}
