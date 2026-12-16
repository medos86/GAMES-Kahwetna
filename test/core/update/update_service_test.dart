import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/update/update_policy.dart';
import 'package:kahwetne/core/update/update_service.dart';

void main() {
  test('renvoie la décision quand la lecture réussit', () async {
    final result = await checkForUpdate(
      installedVersion: '1.0.0',
      loadRemote: () async => const UpdateRemoteValues(
        latestVersion: '2.0.0',
        forceUpdateEnabled: true,
      ),
    );
    expect(result, UpdateKind.forced);
  });

  test('fail open : une erreur de lecture ne bloque jamais', () async {
    final result = await checkForUpdate(
      installedVersion: '1.0.0',
      loadRemote: () async => throw StateError('Firebase absent'),
    );
    expect(result, UpdateKind.none);
  });

  test('fail open : un délai dépassé ne bloque jamais', () async {
    final never = Completer<UpdateRemoteValues>();
    final result = await checkForUpdate(
      installedVersion: '1.0.0',
      loadRemote: () => never.future,
      timeout: const Duration(milliseconds: 10),
    );
    expect(result, UpdateKind.none);
  });
}
