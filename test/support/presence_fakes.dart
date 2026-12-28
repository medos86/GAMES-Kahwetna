import 'package:kahwetne/core/multiplayer/presence_reader.dart';
import 'package:kahwetne/core/multiplayer/room_service.dart';

/// Présence simulée : tous les amis sont connectés. Pour les tests qui ne
/// portent pas sur la présence (#1973).
class AlwaysOnlinePresence implements PresenceReader {
  const AlwaysOnlinePresence();

  @override
  Future<bool> isOnline(String uid) async => true;

  @override
  Future<bool> isBusy(String uid) async => false;
}

/// Refus simulé sans effet : pour les tests qui ne portent pas sur le refus (#1975).
class NoopRoomDecliner implements RoomDecliner {
  const NoopRoomDecliner();

  @override
  Future<void> decline(String code) async {}
}
