import 'package:shared_preferences/shared_preferences.dart';

const String _kActiveRoomKey = 'active_room_code';

/// Code de la salle en cours, pour « Reprendre la partie » (issue #1638).
Future<String?> loadActiveRoom() async {
  final prefs = await SharedPreferences.getInstance();
  final code = prefs.getString(_kActiveRoomKey);
  return (code == null || code.isEmpty) ? null : code;
}

Future<void> saveActiveRoom(String code) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString(_kActiveRoomKey, code);
}

Future<void> clearActiveRoom() async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.remove(_kActiveRoomKey);
}
