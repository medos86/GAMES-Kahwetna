import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Mocks communs aux tests du dossier friends : `shared_preferences` est un
/// plugin natif (chargement de la langue) qui n'existe pas dans flutter_tester.
/// Ce fichier ne s'applique qu'à ce dossier.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({});
  await testMain();
}
