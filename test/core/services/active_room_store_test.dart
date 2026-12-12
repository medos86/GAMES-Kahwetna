// Salle active pour « Reprendre la partie » (#1638).
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/services/active_room_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('aucune salle active au départ', () async {
    expect(await loadActiveRoom(), isNull);
  });

  test('la salle enregistrée est retrouvée, puis oubliée', () async {
    await saveActiveRoom('ABC23');
    expect(await loadActiveRoom(), 'ABC23');

    await clearActiveRoom();
    expect(await loadActiveRoom(), isNull);
  });
}
