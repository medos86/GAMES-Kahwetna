import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/wallet/replay_share.dart';

void main() {
  test('la source est ouverte une seule fois pour plusieurs abonnés', () async {
    var opened = 0;
    final source = StreamController<int>.broadcast();
    final shared = ReplayShare<int>(() {
      opened++;
      return source.stream;
    });

    final a = shared.stream().listen((_) {});
    final b = shared.stream().listen((_) {});
    expect(opened, 1);

    await a.cancel();
    await b.cancel();
    await source.close();
  });

  test('un abonné tardif reçoit la dernière valeur tout de suite', () async {
    final source = StreamController<int>();
    final shared = ReplayShare<int>(() => source.stream);

    final first = shared.stream().listen((_) {});
    source.add(42);
    await Future<void>.delayed(Duration.zero);

    final late = <int>[];
    final second = shared.stream().listen(late.add);
    await Future<void>.delayed(Duration.zero);
    expect(late, [42]);

    await first.cancel();
    await second.cancel();
    await source.close();
  });

  test('la source est fermée quand le dernier abonné se désabonne', () async {
    var cancelled = 0;
    final source = StreamController<int>(
      onCancel: () => cancelled++,
    );
    final shared = ReplayShare<int>(() => source.stream);

    final a = shared.stream().listen((_) {});
    final b = shared.stream().listen((_) {});
    await a.cancel();
    expect(cancelled, 0);
    await b.cancel();
    expect(cancelled, 1);

    await source.close();
  });

  test('une nouvelle écoute après arrêt rouvre la source', () async {
    var opened = 0;
    final shared = ReplayShare<int>(() {
      opened++;
      return const Stream<int>.empty();
    });

    final a = shared.stream().listen((_) {});
    await a.cancel();
    final b = shared.stream().listen((_) {});
    expect(opened, 2);
    await b.cancel();
  });

  test('les erreurs de la source sont transmises à tous les abonnés', () async {
    final source = StreamController<int>();
    final shared = ReplayShare<int>(() => source.stream);
    final errors = <Object>[];

    final a = shared.stream().listen((_) {}, onError: errors.add);
    final b = shared.stream().listen((_) {}, onError: errors.add);
    source.addError('boom');
    await Future<void>.delayed(Duration.zero);
    expect(errors, ['boom', 'boom']);

    await a.cancel();
    await b.cancel();
    await source.close();
  });
}
