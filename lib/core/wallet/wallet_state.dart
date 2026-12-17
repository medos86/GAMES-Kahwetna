/// Solde de pièces du joueur (issues #1890, #1893) : miroir du document wallets/{uid}.
///
/// Le client ne l'écrit jamais : les fonctions serveur créditent et débitent.
const int kAdRewardCoins = 30;
const int kEntryCostCoins = 10;
const int kDailyAdLimit = 10;

class WalletState {
  const WalletState({
    required this.balance,
    required this.adsToday,
    this.lastAdDate,
    this.fromCache = false,
  });

  /// Joueur sans document : 0 pièce, aucune pub vue.
  static const WalletState empty = WalletState(balance: 0, adsToday: 0);

  final int balance;
  final int adsToday;

  /// Jour (AAAA-MM-JJ, heure de Paris) du dernier compteur de pubs.
  final String? lastAdDate;

  /// Vrai quand la valeur vient du cache local : pas de connexion (issue #1896).
  final bool fromCache;

  /// Pubs vues aujourd'hui. Un compteur d'un autre jour compte pour zéro.
  int adsTodayOn(String todayKey) => lastAdDate == todayKey ? adsToday : 0;

  /// Même solde, avec l'indicateur hors connexion donné.
  WalletState withFromCache(bool value) => WalletState(
        balance: balance,
        adsToday: adsToday,
        lastAdDate: lastAdDate,
        fromCache: value,
      );

  factory WalletState.fromMap(
    Map<String, dynamic>? data, {
    bool fromCache = false,
  }) {
    if (data == null) {
      return WalletState(balance: 0, adsToday: 0, fromCache: fromCache);
    }
    return WalletState(
      balance: (data['balance'] as num?)?.toInt() ?? 0,
      adsToday: (data['adsToday'] as num?)?.toInt() ?? 0,
      lastAdDate: data['lastAdDate'] as String?,
      fromCache: fromCache,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is WalletState &&
      other.balance == balance &&
      other.adsToday == adsToday &&
      other.lastAdDate == lastAdDate &&
      other.fromCache == fromCache;

  @override
  int get hashCode => Object.hash(balance, adsToday, lastAdDate, fromCache);
}

/// Jour calendaire de Paris (AAAA-MM-JJ) pour un instant donné.
/// Heure d'été UE : du dernier dimanche de mars 01:00 UTC au dernier dimanche d'octobre 01:00 UTC.
String parisDayKey(DateTime instant) {
  final utc = instant.toUtc();
  final offsetHours = _isParisSummer(utc) ? 2 : 1;
  final local = utc.add(Duration(hours: offsetHours));
  final y = local.year.toString().padLeft(4, '0');
  final m = local.month.toString().padLeft(2, '0');
  final d = local.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

bool _isParisSummer(DateTime utc) {
  final start = _lastSundayUtc(utc.year, 3);
  final end = _lastSundayUtc(utc.year, 10);
  return utc.isAfter(start) && utc.isBefore(end);
}

DateTime _lastSundayUtc(int year, int month) {
  // Dernier jour du mois, puis recul jusqu'au dimanche (DateTime.sunday == 7).
  var day = DateTime.utc(year, month + 1, 0, 1);
  while (day.weekday != DateTime.sunday) {
    day = day.subtract(const Duration(days: 1));
  }
  return day;
}
