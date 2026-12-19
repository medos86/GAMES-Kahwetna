import 'online_game.dart';
import 'room_code.dart';

/// Texte d'invitation à envoyer à un copain (issue #1637). Le code y figure
/// après un libellé fixe, pour que l'invité le retrouve en collant le message.
String buildInviteText(
  String code, {
  bool arabic = false,
  OnlineGame game = chkobbaGame,
}) {
  if (arabic) {
    return 'تعال العب ${game.arabicLabel} معايا! الرمز: $code\n'
        'افتح التطبيق وأدخل الرمز، أو الصق هذه الرسالة كاملة.';
  }
  return 'Viens jouer ${game.frenchLabel} avec moi ! Code : $code\n'
      'Ouvre l\'appli et colle ce message dans « Code de la salle ».';
}

final RegExp _labelled = RegExp(
  r'(?:Code|الرمز)\s*:\s*([A-Za-z0-9]{4,6})',
  caseSensitive: false,
);

/// Extrait le code d'un message collé. Renvoie null si rien de valide n'est trouvé.
/// Un code tapé seul est accepté tel quel.
String? extractRoomCode(String raw) {
  final match = _labelled.firstMatch(raw);
  if (match != null && isValidRoomCode(match.group(1)!)) {
    return normalizeRoomCode(match.group(1)!);
  }
  if (isValidRoomCode(raw)) return normalizeRoomCode(raw);
  return null;
}
