import 'package:material_ui/material_ui.dart';

import '../../core/i18n/app_language.dart';
import '../../core/menu/menu_models.dart';
import '../../core/stats/game_kpis.dart';
import '../../core/stats/game_record.dart';
import '../../core/stats/game_stats_store.dart';
import '../../core/strings.dart';
import '../../core/theme/comic_palette.dart';
import '../../core/theme/stats_palette.dart';
import '../../core/wallet/wallet_ledger_source.dart';
import '../../core/wallet/wallet_source.dart';
import '../../core/wallet/wallet_state.dart';
import '../../widgets/comic/comic_back_leading.dart';
import '../../widgets/comic/comic_backdrop.dart';
import '../../widgets/comic/comic_panel.dart';
import '../../widgets/pressable.dart';
import '../stats/game_stats_entry.dart';
import '../stats/widgets/stats_card.dart';
import '../stats/widgets/stat_kpi_card.dart';
import '../wallet/wallet_screen.dart';
import 'profile_section.dart';

/// Écran Profil (#638, #2328) : ouvert par la pastille avatar + pseudo du menu.
/// Avatar et pseudo, solde, indicateurs tous jeux confondus et détail par jeu.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    super.key,
    this.wallet,
    this.ledger,
    this.store = const SharedPreferencesGameStatsStore(),
  });

  /// Solde en direct. Null : joueur hors ligne, la case solde est masquée.
  final WalletSource? wallet;

  final GameStatsStore store;

  /// Historique du portefeuille (tests). Par défaut : le réel.
  final WalletLedgerSource? ledger;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late Future<Map<GameEntry, List<GameRecord>>> _records = _load();

  Future<Map<GameEntry, List<GameRecord>>> _load() async => {
        for (final game in gameEntries)
          game: await widget.store.load(statsGameIdFor(game.route)!),
      };

  @override
  Widget build(BuildContext context) {
    final wallet = widget.wallet;
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Scaffold(
        backgroundColor: ComicPalette.paper,
        body: ComicBackdrop(
          child: SafeArea(
            child: Column(
              children: [
                const _Header(),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    children: [
                      const ComicPanel(
                        color: ComicPalette.white,
                        radius: 14,
                        child: ProfileSection(showTitle: false),
                      ),
                      if (wallet != null) ...[
                        const SizedBox(height: 16),
                        _BalanceTile(wallet: wallet, ledger: widget.ledger),
                      ],
                      const SizedBox(height: 16),
                      FutureBuilder<Map<GameEntry, List<GameRecord>>>(
                        future: _records,
                        builder: (context, snapshot) {
                          final data = snapshot.data;
                          if (data == null) return const SizedBox.shrink();
                          return _Stats(records: data, onOpen: _openGame);
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openGame(GameEntry game) {
    openGameStats(
      context,
      game: statsGameIdFor(game.route)!,
      title: game.name,
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      child: Row(
        children: [
          const ComicBackLeading(),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              Strings.profileSection,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontFamily: 'Bangers',
                fontSize: 34,
                letterSpacing: 1.5,
                color: ComicPalette.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Solde de pièces en direct ; un appui ouvre le portefeuille.
class _BalanceTile extends StatelessWidget {
  const _BalanceTile({required this.wallet, this.ledger});

  final WalletSource wallet;
  final WalletLedgerSource? ledger;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<WalletState>(
      stream: wallet.watch(),
      builder: (context, snapshot) {
        final balance = (snapshot.data ?? WalletState.empty).balance;
        return Pressable(
          semanticLabel: '${Strings.walletScreenTitle} : $balance',
          onTap: () => Navigator.of(context).push<void>(
            MaterialPageRoute<void>(
              builder: (_) => WalletScreen(wallet: wallet, ledger: ledger),
            ),
          ),
          child: ComicPanel(
            key: const Key('profile-balance'),
            color: ComicPalette.gold,
            radius: 14,
            child: _Line(
              icon: Icons.monetization_on,
              title: Strings.walletScreenTitle,
              value: '$balance',
            ),
          ),
        );
      },
    );
  }
}

class _Stats extends StatelessWidget {
  const _Stats({required this.records, required this.onOpen});

  final Map<GameEntry, List<GameRecord>> records;
  final ValueChanged<GameEntry> onOpen;

  @override
  Widget build(BuildContext context) {
    final all = [for (final list in records.values) ...list]
      ..sort((a, b) => a.playedAt.compareTo(b.playedAt));
    final kpis = GameKpis.compute(all);
    final rate = kpis.winRate;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _KpiRow(
          left: (t('statsGames'), '${kpis.played}'),
          right: (t('profileWins'), '${kpis.wins}'),
        ),
        const SizedBox(height: 12),
        _KpiRow(
          left: (
            t('statsWinRate'),
            rate == null ? '—' : '${(rate * 100).round()} %',
          ),
          right: (t('statsLongestStreak'), '${kpis.bestWinStreak}'),
        ),
        const SizedBox(height: 22),
        Text(
          t('profileByGame'),
          style: const TextStyle(
            fontFamily: 'Bangers',
            fontSize: 24,
            letterSpacing: 0.8,
            color: ComicPalette.ink,
          ),
        ),
        const SizedBox(height: 8),
        for (final entry in records.entries) ...[
          Pressable(
            semanticLabel: entry.key.name,
            onTap: () => onOpen(entry.key),
            child: ComicPanel(
              shadowOffset: statsShadow,
              outlineWidth: 2,
              key: Key('profile-game-${entry.key.name}'),
              color: statsAccentFor(statsGameIdFor(entry.key.route)!),
              radius: 14,
              child: _Line(
                icon: Icons.bar_chart,
                title: entry.key.name,
                value: tf('profileGameLine', {
                  'wins': '${entry.value.where((r) => r.won).length}',
                  'played': '${entry.value.length}',
                }),
              ),
            ),
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

/// Deux cases d'indicateurs côte à côte, de même hauteur.
class _KpiRow extends StatelessWidget {
  const _KpiRow({required this.left, required this.right});

  final (String, String) left;
  final (String, String) right;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: StatKpiCard(label: left.$1, value: left.$2)),
          const SizedBox(width: 12),
          Expanded(child: StatKpiCard(label: right.$1, value: right.$2)),
        ],
      ),
    );
  }
}

/// Ligne « icône, titre, valeur » d'une case.
class _Line extends StatelessWidget {
  const _Line({required this.icon, required this.title, required this.value});

  final IconData icon;
  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(
      fontWeight: FontWeight.w900,
      fontSize: 16,
      color: ComicPalette.ink,
    );
    return Row(
      children: [
        Icon(icon, color: ComicPalette.ink),
        const SizedBox(width: 10),
        Expanded(child: Text(title, style: style)),
        Flexible(child: Text(value, textAlign: TextAlign.end, style: style)),
      ],
    );
  }
}
