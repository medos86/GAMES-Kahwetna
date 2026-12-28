import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/in_game_status.dart';
import 'package:kahwetne/core/multiplayer/presence_rtdb.dart';
import 'package:material_ui/material_ui.dart';

class _FakeStore implements PresenceStore {
  final _connected = StreamController<bool>.broadcast();
  final List<String> ops = [];
  bool fails = false;

  @override
  Stream<bool> get connected => _connected.stream;

  void setConnected(bool value) => _connected.add(value);

  @override
  Future<void> onDisconnectSet(String path, String value) async {
    if (fails) throw StateError('refusé');
    ops.add('onDisconnect $path=$value');
  }

  @override
  Future<void> set(String path, String value) async {
    ops.add('set $path=$value');
  }
}

Future<void> _flush() => Future<void>.delayed(Duration.zero);

void main() {
  late _FakeStore store;
  late InGameStatus status;

  setUp(() async {
    store = _FakeStore();
    status = InGameStatus();
    await status.attach(store, 'abc');
  });

  test('entrée puis sortie : playing puis free, onDisconnect avant', () async {
    status.enter();
    await _flush();
    status.leave();
    await _flush();
    expect(store.ops, [
      'onDisconnect busy/abc=free',
      'set busy/abc=playing',
      'onDisconnect busy/abc=free',
      'set busy/abc=free',
    ]);
  });

  test('deux écrans : libre seulement après le dernier', () async {
    status
      ..enter()
      ..enter()
      ..leave();
    await _flush();
    expect(store.ops.last, 'set busy/abc=playing');
    status.leave();
    await _flush();
    expect(store.ops.last, 'set busy/abc=free');
  });

  test('reconnexion pendant la partie : état republié', () async {
    status.enter();
    await _flush();
    store.ops.clear();
    store.setConnected(true);
    await _flush();
    expect(store.ops.last, 'set busy/abc=playing');
  });

  test('écriture refusée : aucune exception', () async {
    store.fails = true;
    status.enter();
    await _flush();
    expect(store.ops, isEmpty);
  });

  test('detach : plus aucune écriture', () async {
    await status.detach();
    status.enter();
    store.setConnected(true);
    await _flush();
    expect(store.ops, isEmpty);
  });

  testWidgets('InGame marque le joueur tant que l\'écran est monté',
      (tester) async {
    await tester.pumpWidget(InGame(status: status, child: const SizedBox()));
    await tester.pump();
    expect(store.ops.last, 'set busy/abc=playing');
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    expect(store.ops.last, 'set busy/abc=free');
  });

  test('règles RTDB busy : écriture sur son seul uid', () {
    final raw = File('database.rules.json').readAsStringSync();
    final root = (jsonDecode(raw) as Map<String, dynamic>)['rules'];
    final uid = (root as Map<String, dynamic>)['busy'][r'$uid'];
    expect(uid['.read'], 'auth != null');
    expect(uid['.write'], r'auth != null && auth.uid === $uid');
    expect(uid['.validate'], contains("'playing'"));
  });
}
