import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/foundation.dart';

import 'update_policy.dart';

/// Valeurs lues dans Firebase Remote Config (issue #1856).
final class UpdateRemoteValues {
  const UpdateRemoteValues({
    this.latestVersion,
    this.forceUpdateEnabled = false,
  });

  final String? latestVersion;
  final bool forceUpdateEnabled;
}

/// Compare la version installée à la dernière version publiée.
///
/// Fail open : si la lecture échoue ou dépasse [timeout] (pas de réseau, Firebase absent),
/// le résultat est [UpdateKind.none] et le jeu reste jouable hors ligne.
Future<UpdateKind> checkForUpdate({
  required String installedVersion,
  required Future<UpdateRemoteValues> Function() loadRemote,
  Duration timeout = const Duration(seconds: 3),
}) async {
  try {
    final remote = await loadRemote().timeout(timeout);
    return decideUpdate(
      installed: installedVersion,
      latest: remote.latestVersion,
      enabled: remote.forceUpdateEnabled,
    );
  } catch (error) {
    debugPrint('Vérification de mise à jour ignorée : $error');
    return UpdateKind.none;
  }
}

/// Lecture réelle dans Firebase Remote Config. Les clés sont `latest_version` et `force_update_enabled`.
Future<UpdateRemoteValues> loadRemoteUpdateValues() async {
  final config = FirebaseRemoteConfig.instance;
  await config.setDefaults(const {
    'latest_version': '',
    'force_update_enabled': false,
  });
  await config.fetchAndActivate();
  return UpdateRemoteValues(
    latestVersion: config.getString('latest_version'),
    forceUpdateEnabled: config.getBool('force_update_enabled'),
  );
}
