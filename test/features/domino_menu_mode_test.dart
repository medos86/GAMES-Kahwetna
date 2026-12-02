import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/menu/menu_models.dart';

void main() {
  test('le Domino envoie son mode (aide ou défi) vers la route', () {
    final domino = gameEntries.firstWhere((g) => g.name == 'Domino');
    final request = LaunchRequest(
      game: domino,
      difficulty: Difficulty.moyen,
      target: 50,
      players: 1,
      mode: 'defi',
    );
    expect(
      request.location,
      '${domino.route}?difficulty=moyen&target=50&mode=defi',
    );
  });
}
