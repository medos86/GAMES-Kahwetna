import 'dart:async';

import 'package:kahwetne/core/services/ads_service.dart';

/// Les tests ne démarrent pas le SDK publicitaire réel (#1958) : son minuteur de
/// consentement resterait en attente et ferait échouer les tests.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  AdsService.waitUntilReady = () async {};
  await testMain();
}
