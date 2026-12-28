// #1027 : à la reprise, les avatars sauvegardés reprennent leur place.
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/menu/menu_models.dart';
import 'package:kahwetne/features/coinche/coinche_controller.dart';

CoincheController makeController() => CoincheController(
      target: 1000,
      difficulty: Difficulty.moyen,
      random: () => 0.5,
    );

void main() {
  const first = ['cat', 'lion', 'tiger', 'panda'];
  const other = ['dog', 'panda', 'lion', 'tiger'];

  test('les avatars sont sauvegardés puis restaurés', () {
    final a = makeController()..seatAvatars(first);
    final json = a.snapshot()!;
    expect(json['avatars'], first);

    final b = makeController()..applySnapshot(json);
    expect(b.avatarIds, first);
    a.dispose();
    b.dispose();
  });

  test('un tirage tardif ne remplace pas les adversaires repris', () {
    final a = makeController()..seatAvatars(first);
    final b = makeController()
      ..applySnapshot(a.snapshot()!)
      ..seatAvatars(other);
    // Siège 0 = profil courant, adversaires = sauvegarde.
    expect(b.avatarIds, ['dog', 'lion', 'tiger', 'panda']);
    a.dispose();
    b.dispose();
  });

  test('une reprise après le tirage remplace les adversaires tirés', () {
    final a = makeController()..seatAvatars(first);
    final b = makeController()
      ..seatAvatars(other)
      ..applySnapshot(a.snapshot()!);
    expect(b.avatarIds, ['dog', 'lion', 'tiger', 'panda']);
    a.dispose();
    b.dispose();
  });

  test('une ancienne sauvegarde sans avatars garde le tirage', () {
    final a = makeController();
    final json = a.snapshot()!;
    expect(json.containsKey('avatars'), isFalse);
    final b = makeController()
      ..seatAvatars(other)
      ..applySnapshot(json);
    expect(b.avatarIds, other);
    a.dispose();
    b.dispose();
  });
}
