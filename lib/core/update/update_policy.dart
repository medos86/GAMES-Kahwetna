/// Décision de mise à jour (issue #1856).
///
/// - [UpdateKind.none] : rien à afficher.
/// - [UpdateKind.soft] : version mineure ou patch plus récente, fermable.
/// - [UpdateKind.forced] : version majeure plus récente, bloquante.
enum UpdateKind { none, soft, forced }

/// Version sémantique `majeure.mineure.patch` (le numéro de build `+N` est ignoré).
final class AppVersion implements Comparable<AppVersion> {
  const AppVersion(this.major, this.minor, this.patch);

  final int major;
  final int minor;
  final int patch;

  /// Lit « 1.2.3 » ou « 1.2.3+4 ». Renvoie `null` si la valeur est illisible.
  static AppVersion? tryParse(String? raw) {
    if (raw == null) return null;
    final core = raw.trim().split('+').first;
    final parts = core.split('.');
    if (parts.isEmpty || parts.length > 3) return null;
    final numbers = <int>[];
    for (final part in parts) {
      final value = int.tryParse(part);
      if (value == null || value < 0) return null;
      numbers.add(value);
    }
    while (numbers.length < 3) {
      numbers.add(0);
    }
    return AppVersion(numbers[0], numbers[1], numbers[2]);
  }

  @override
  int compareTo(AppVersion other) {
    if (major != other.major) return major.compareTo(other.major);
    if (minor != other.minor) return minor.compareTo(other.minor);
    return patch.compareTo(other.patch);
  }

  @override
  bool operator ==(Object other) =>
      other is AppVersion && compareTo(other) == 0;

  @override
  int get hashCode => Object.hash(major, minor, patch);

  @override
  String toString() => '$major.$minor.$patch';
}

/// Décide quoi afficher. Sans kill switch, sans version lisible ou à jour : [UpdateKind.none].
/// Majeure différente : [UpdateKind.forced]. Même majeure, plus récente : [UpdateKind.soft].
UpdateKind decideUpdate({
  required String installed,
  required String? latest,
  required bool enabled,
}) {
  if (!enabled) return UpdateKind.none;
  final current = AppVersion.tryParse(installed);
  final target = AppVersion.tryParse(latest);
  if (current == null || target == null) return UpdateKind.none;
  if (current.compareTo(target) >= 0) return UpdateKind.none;
  if (current.major < target.major) return UpdateKind.forced;
  return UpdateKind.soft;
}
