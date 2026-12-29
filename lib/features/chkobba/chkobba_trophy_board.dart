import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/services/card_animations.dart';
import '../../core/i18n/app_language.dart';
import '../../core/theme/comic_palette.dart';
import '../../core/theme/scoba_palette.dart';
import '../../game/chkobba.dart';
import '../../game/chkobba_trophies.dart';
import '../../game/common.dart';

/// Clé du choix « médaillons affichés » (#2296).
const String kChkobbaTrophiesKey = 'chkobba_trophies_visible';

const double _medal = 42;

Color _colorOf(Player p) =>
    p == Player.player ? ScobaPalette.blueText : ScobaPalette.redText;

/// Camp qui a strictement plus de cartes pour ce point ; null si égalité.
Player? trophyLeader(TrophyProgress progress) =>
    progress.player == progress.opponent
        ? null
        : progress.player > progress.opponent
            ? Player.player
            : Player.opponent;

/// Les 4 médaillons de la manche. Un tap les masque ou les réaffiche.
class ChkobbaTrophyBoard extends StatefulWidget {
  const ChkobbaTrophyBoard({
    super.key,
    required this.won,
    required this.visibleByDefault,
  });

  /// Cartes arrivées au tas de chaque joueur.
  final Map<Player, List<ChkobbaCard>> won;

  /// Choix tant que le joueur n'a rien touché (faux en Difficile).
  final bool visibleByDefault;

  @override
  State<ChkobbaTrophyBoard> createState() => _ChkobbaTrophyBoardState();
}

class _ChkobbaTrophyBoardState extends State<ChkobbaTrophyBoard> {
  bool? _choice;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((prefs) {
      final saved = prefs.getBool(kChkobbaTrophiesKey);
      if (mounted && saved != null && _choice == null) {
        setState(() => _choice = saved);
      }
    });
  }

  Future<void> _toggle(bool visible) async {
    setState(() => _choice = visible);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(kChkobbaTrophiesKey, visible);
  }

  @override
  Widget build(BuildContext context) {
    final visible = _choice ?? widget.visibleByDefault;
    Widget medal(ChkobbaTrophy trophy) => ChkobbaTrophyMedal(
          key: ValueKey('trophy:${trophy.name}'),
          trophy: trophy,
          progress: trophyProgress(trophy, widget.won),
        );
    return GestureDetector(
      key: const ValueKey('trophy-toggle'),
      behavior: HitTestBehavior.opaque,
      onTap: () => _toggle(!visible),
      child: visible
          ? Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final row in const [
                  [ChkobbaTrophy.cards, ChkobbaTrophy.deniers],
                  [ChkobbaTrophy.bermila, ChkobbaTrophy.haya],
                ])
                  Padding(
                    padding: const EdgeInsets.all(2),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        medal(row[0]),
                        const SizedBox(width: 4),
                        medal(row[1]),
                      ],
                    ),
                  ),
              ],
            )
          : Semantics(
              button: true,
              label: t('trophyShow'),
              child: const Padding(
                padding: EdgeInsets.all(12),
                child: Icon(
                  Icons.emoji_events,
                  size: 30,
                  color: ComicPalette.gold,
                ),
              ),
            ),
    );
  }
}

/// Un médaillon : duel bleu / rouge, rebond à chaque prise, pulsation près du
/// but, éclat doré quand le point est assuré. Toutes les animations sont finies.
class ChkobbaTrophyMedal extends StatefulWidget {
  const ChkobbaTrophyMedal({
    super.key,
    required this.trophy,
    required this.progress,
  });

  final ChkobbaTrophy trophy;
  final TrophyProgress progress;

  @override
  State<ChkobbaTrophyMedal> createState() => ChkobbaTrophyMedalState();
}

class ChkobbaTrophyMedalState extends State<ChkobbaTrophyMedal>
    with TickerProviderStateMixin {
  late final AnimationController _hit = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 600),
  );
  late final AnimationController _lock = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  );

  late final AnimationController _lead = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @visibleForTesting
  bool get leadChanging => _lead.isAnimating;

  @visibleForTesting
  bool get celebrating => _lock.isAnimating;

  @override
  void didUpdateWidget(ChkobbaTrophyMedal old) {
    super.didUpdateWidget(old);
    if (!cardAnimations.value) return;
    final now = widget.progress;
    final before = old.progress;
    if (now.owner != null && before.owner == null) {
      _lock.forward(from: 0);
    } else if (now.player > before.player || now.opponent > before.opponent) {
      _hit.forward(from: 0);
    }
    final leader = trophyLeader(now);
    if (leader != null && leader != trophyLeader(before)) {
      _lead.forward(from: 0);
    }
    if (now.near && !before.near) _pulse.forward(from: 0);
  }

  @override
  void dispose() {
    _hit.dispose();
    _lock.dispose();
    _pulse.dispose();
    _lead.dispose();
    super.dispose();
  }

  String get _glyph => switch (widget.trophy) {
        ChkobbaTrophy.cards => '🂠',
        ChkobbaTrophy.deniers => '♦',
        ChkobbaTrophy.bermila => widget.progress.sixes ? '×6' : '×7',
        ChkobbaTrophy.haya => '7♦',
      };

  String get _label => t(switch (widget.trophy) {
        ChkobbaTrophy.cards => 'trophyCards',
        ChkobbaTrophy.deniers => 'trophyDeniers',
        ChkobbaTrophy.bermila => 'trophyBermila',
        ChkobbaTrophy.haya => 'trophyHaya',
      });

  @override
  Widget build(BuildContext context) {
    final p = widget.progress;
    final owner = p.owner;
    final ink = owner == null ? ComicPalette.ink : ComicPalette.white;
    return Semantics(
      container: true,
      label: '$_label ${p.player} - ${p.opponent} / ${p.need}',
      excludeSemantics: true,
      child: AnimatedBuilder(
        animation: Listenable.merge([_hit, _lock, _pulse, _lead]),
        builder: (context, _) {
          final scale = 1 +
              0.22 * math.sin(math.pi * _hit.value) +
              0.5 * math.sin(math.pi * _lock.value) +
              0.12 * math.sin(3 * math.pi * _pulse.value).abs();
          return Transform.scale(
            scale: scale,
            child: CustomPaint(
              size: const Size.square(_medal),
              painter: _MedalPainter(
                progress: p,
                burst: _lock.value,
                lead: _lead.value,
              ),
              child: SizedBox.square(
                dimension: _medal,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      _glyph,
                      style: TextStyle(
                        fontSize: 15,
                        height: 1,
                        fontWeight: FontWeight.w900,
                        color: ink,
                      ),
                    ),
                    Text(
                      owner != null ? '✓' : '${p.player}·${p.opponent}',
                      style: TextStyle(
                        fontFamily: 'Bangers',
                        fontSize: 11,
                        height: 1.1,
                        color: ink,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _MedalPainter extends CustomPainter {
  const _MedalPainter({
    required this.progress,
    required this.burst,
    required this.lead,
  });

  /// Avancée de l'éclat « nouveau meneur » (0 = aucun).
  final double lead;

  final TrophyProgress progress;

  /// Avancée de la célébration (0 = aucune).
  final double burst;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = size.center(Offset.zero);
    final radius = size.width / 2;
    final owner = progress.owner;

    // Rayons et onde dorés au verrouillage.
    if (burst > 0 && burst < 1) {
      final fade = 1 - burst;
      final gold = Paint()
        ..color = ComicPalette.gold.withValues(alpha: fade)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round;
      canvas.drawCircle(centre, radius * (1 + 1.4 * burst), gold);
      for (var i = 0; i < 10; i++) {
        final angle = i * math.pi / 5 + burst;
        final dir = Offset(math.cos(angle), math.sin(angle));
        canvas.drawLine(
          centre + dir * radius * (1.1 + burst),
          centre + dir * radius * (1.5 + 1.4 * burst),
          gold,
        );
      }
    }

    // Halo à la couleur du meneur, et onde quand l'avantage change (#2333).
    final leader = owner == null ? trophyLeader(progress) : null;
    if (leader != null) {
      canvas.drawCircle(
        centre,
        radius + 2.5,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = _colorOf(leader),
      );
      if (lead > 0 && lead < 1) {
        canvas.drawCircle(
          centre,
          radius * (1 + lead),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 4 * (1 - lead)
            ..color = _colorOf(leader).withValues(alpha: 1 - lead),
        );
      }
    }

    canvas.drawCircle(
      centre,
      radius,
      Paint()..color = owner == null ? ComicPalette.paper : _colorOf(owner),
    );
    canvas.drawCircle(
      centre,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = owner == null ? ComicPalette.ink : ComicPalette.gold,
    );
    if (owner != null) return;

    // Duel : bleu monte à gauche, rouge monte à droite.
    final ring = Rect.fromCircle(center: centre, radius: radius - 3);
    for (final p in Player.values) {
      final share = math.min(1.0, progress.of(p) / progress.need);
      if (share == 0) continue;
      final sweep = math.pi * share * (p == Player.player ? 1 : -1);
      canvas.drawArc(
        ring,
        math.pi / 2,
        sweep,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..color = _colorOf(p),
      );
    }
  }

  @override
  bool shouldRepaint(_MedalPainter old) =>
      old.burst != burst ||
      old.lead != lead ||
      old.progress.player != progress.player ||
      old.progress.opponent != progress.opponent ||
      old.progress.owner != progress.owner;
}
