import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/wallet/wallet_offline.dart';
import 'package:kahwetne/core/wallet/wallet_state.dart';

const _grace = Duration(milliseconds: 60);

WalletState _cache(int balance) =>
    WalletState(balance: balance, adsToday: 0, fromCache: true);
WalletState _server(int balance) =>
    WalletState(balance: balance, adsToday: 0, fromCache: false);

void main() {
  test('serveur seul : en ligne, émis tout de suite', () async {
    final raw = StreamController<WalletState>();
    final out = <WalletState>[];
    final sub = withOfflineGrace(raw.stream, grace: _grace).listen(out.add);

    raw.add(_server(40));
    await Future<void>.delayed(const Duration(milliseconds: 5));
    expect(out.map((s) => s.fromCache), [false]);
    await sub.cancel();
    await raw.close();
  });

  test('cache puis serveur à temps : jamais annoncé hors connexion', () async {
    final raw = StreamController<WalletState>();
    final out = <WalletState>[];
    final sub = withOfflineGrace(raw.stream, grace: _grace).listen(out.add);

    raw.add(_cache(40));
    await Future<void>.delayed(const Duration(milliseconds: 10));
    raw.add(_server(45));
    await Future<void>.delayed(_grace + const Duration(milliseconds: 40));

    expect(out.any((s) => s.fromCache), isFalse);
    expect(out.last.balance, 45);
    await sub.cancel();
    await raw.close();
  });

  test('cache seul après le délai : hors connexion, solde gardé', () async {
    final raw = StreamController<WalletState>();
    final out = <WalletState>[];
    final sub = withOfflineGrace(raw.stream, grace: _grace).listen(out.add);

    raw.add(_cache(40));
    await Future<void>.delayed(const Duration(milliseconds: 5));
    expect(out.single.fromCache, isFalse); // Affiché tout de suite.

    await Future<void>.delayed(_grace + const Duration(milliseconds: 40));
    expect(out.last.fromCache, isTrue);
    expect(out.last.balance, 40);
    await sub.cancel();
    await raw.close();
  });
}
