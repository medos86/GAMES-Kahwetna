import 'dart:async';

import 'device_tokens.dart';
import 'push_gateway.dart';

/// Enregistre le jeton FCM du joueur après une action de sa part (#1985).
/// Ne demande jamais la permission au lancement. Refus définitif : on n'insiste pas.
class DeviceTokenService {
  DeviceTokenService({required this.gateway, required this.registry});

  final PushGateway gateway;
  final DeviceTokenRegistry registry;

  String? _uid;
  String _locale = 'fr';
  StreamSubscription<String>? _refreshSub;

  /// [userActed] doit être vrai seulement après une action explicite (envoi d'invitation...).
  Future<void> ensureRegistered({
    required String uid,
    required String locale,
    required bool userActed,
  }) async {
    if (!userActed) return;
    _uid = uid;
    _locale = locale;

    var permission = await gateway.permission();
    final ask = shouldAskNotificationPermission(
      userActed: userActed,
      alreadyGranted: permission == PushPermission.granted,
      deniedForever: permission == PushPermission.denied,
    );
    if (ask) permission = await gateway.requestPermission();
    if (permission != PushPermission.granted) return;

    final token = await gateway.token();
    if (token != null && token.isNotEmpty) {
      await registry.register(uid: uid, token: token, locale: locale);
    }
    _refreshSub ??= gateway.tokenRefreshes.listen((fresh) {
      final current = _uid;
      if (current == null || fresh.isEmpty) return;
      unawaited(
        registry.register(uid: current, token: fresh, locale: _locale),
      );
    });
  }

  /// Au lancement : enregistre le jeton seulement si la permission est déjà accordée.
  /// Ne demande jamais la permission (#1985, #2193), donc sans effet pour un joueur qui n'a rien accordé.
  Future<void> registerIfGranted({
    required String uid,
    required String locale,
  }) async {
    if (await gateway.permission() != PushPermission.granted) return;
    _uid = uid;
    _locale = locale;
    final token = await gateway.token();
    if (token != null && token.isNotEmpty) {
      await registry.register(uid: uid, token: token, locale: locale);
    }
    _refreshSub ??= gateway.tokenRefreshes.listen((fresh) {
      final current = _uid;
      if (current == null || fresh.isEmpty) return;
      unawaited(
        registry.register(uid: current, token: fresh, locale: _locale),
      );
    });
  }

  /// Déconnexion : le jeton ne reçoit plus les invitations de ce joueur.
  Future<void> signOut() async {
    _uid = null;
    await _refreshSub?.cancel();
    _refreshSub = null;
    await registry.unregister();
  }
}
