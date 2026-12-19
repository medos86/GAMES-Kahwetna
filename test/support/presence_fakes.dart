import 'package:kahwetne/core/multiplayer/presence_reader.dart';

/// Présence simulée : tous les amis sont connectés. Pour les tests qui ne
/// portent pas sur la présence (#1973).
class AlwaysOnlinePresence implements PresenceReader {
  const AlwaysOnlinePresence();

  @override
  Future<bool> isOnline(String uid) async => true;
}
