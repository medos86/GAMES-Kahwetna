import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/friends/replay_stream.dart';

void main() {
  test('un nouvel abonné reçoit la dernière valeur tout de suite', () async {
    final source = StreamController<int>();
    addTearDown(source.close);
    final replay = ReplayStream<int>(source.stream);
    addTearDown(replay.dispose);

    source.add(3);
    await Future<void>.delayed(Duration.zero);

    expect(await replay.stream.first, 3);
  });

  test('plusieurs lecteurs reçoivent les mêmes événements', () async {
    final source = StreamController<int>();
    addTearDown(source.close);
    final replay = ReplayStream<int>(source.stream);
    addTearDown(replay.dispose);

    final first = <int>[];
    final second = <int>[];
    final subA = replay.stream.listen(first.add);
    final subB = replay.stream.listen(second.add);
    addTearDown(subA.cancel);
    addTearDown(subB.cancel);

    source.add(1);
    source.add(2);
    await Future<void>.delayed(Duration.zero);

    expect(first, [1, 2]);
    expect(second, [1, 2]);
  });

  test('ne lit la source qu\'une seule fois', () async {
    var listens = 0;
    final source = StreamController<int>.broadcast(onListen: () => listens++);
    addTearDown(source.close);
    final replay = ReplayStream<int>(source.stream);
    addTearDown(replay.dispose);

    final sub1 = replay.stream.listen((_) {});
    final sub2 = replay.stream.listen((_) {});
    addTearDown(sub1.cancel);
    addTearDown(sub2.cancel);

    expect(listens, 1);
  });
}
