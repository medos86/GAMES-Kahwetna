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

const Size _chip = Size(50, 40);

Color _colorOf(Player p) =>
    p == Player.player ? ScobaPalette.blueText : ScobaPalette.redText;

/// Camp qui a strictement plus de cartes pour ce point ; null si égalité.
Player? trophyLeader(TrophyProgress progress) =>
    progress.player == progress.opponent
        ? null
        : progress.player > progress.opponent
            ? Player.player
            : Player.opponent;

/// La barre de score de la manche (#2340). Un tap les masque ou les réaffiche.
class ChkobbaTrophyBoard extends StatefulWidget {
  const ChkobbaTrophyBoard({
    super.key,
    required this.won,
    required this.visibleByDefault,
    this.chkobbas = const {},
  });

  /// Chkobbas de la manche par joueur.
  final Map<Player, int> chkobbas;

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
          progress:
              trophyProgress(trophy, widget.won, chkobbas: widget.chkobbas),
        );
    return GestureDetector(
      key: const ValueKey('trophy-toggle'),
      behavior: HitTestBehavior.opaque,
      onTap: () => _toggle(!visible),
      child: visible
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final trophy in ChkobbaTrophy.values)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: medal(trophy),
                  ),
              ],
            )
          : Semantics(
              button: true,
              label: t('trophyShow'),
              child: const Padding(
                padding: EdgeInsets.all(6),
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

/// Une pastille : duel bleu / rouge, rebond à chaque prise, pulsation près du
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

  /// Titre en clair : « Les 7 », puis « Les 6 » quand les 7 sont à 2 partout.
  String get _title => t(switch (widget.trophy) {
        ChkobbaTrophy.cards => 'trophyCards',
        ChkobbaTrophy.deniers => 'trophyDeniers',
        ChkobbaTrophy.bermila =>
          widget.progress.sixes ? 'trophySixes' : 'trophySevens',
        ChkobbaTrophy.haya => 'trophyHayaShort',
        ChkobbaTrophy.chkobba => 'trophyChkobba',
      });

  String get _label => t(switch (widget.trophy) {
        ChkobbaTrophy.cards => 'trophyCards',
        ChkobbaTrophy.deniers => 'trophyDeniers',
        ChkobbaTrophy.bermila => 'trophyBermila',
        ChkobbaTrophy.haya => 'trophyHaya',
        ChkobbaTrophy.chkobba => 'trophyChkobba',
      });

  /// Point assuré : ✓ pour moi, ✗ pour l'adversaire. Sinon « moi - lui ».
  Widget _value(Color ink) {
    final p = widget.progress;
    final style = TextStyle(
      fontFamily: 'Bangers',
      fontSize: 16,
      height: 1.1,
      color: ink,
    );
    if (p.owner != null) {
      return Text(p.owner == Player.player ? '✓' : '✗', style: style);
    }
    if (p.draw) return Text('=', style: style);
    if (widget.trophy == ChkobbaTrophy.haya) return Text('?', style: style);
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: '${p.player}',
            style: TextStyle(color: _colorOf(Player.player)),
          ),
          const TextSpan(text: ' - '),
          TextSpan(
            text: '${p.opponent}',
            style: TextStyle(color: _colorOf(Player.opponent)),
          ),
        ],
      ),
      textDirection: TextDirection.ltr,
      style: style,
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.progress;
    final owner = p.owner;
    final ink = owner == null ? ComicPalette.ink : ComicPalette.white;
    return Semantics(
      container: true,
      label: p.need == 0
          ? '$_label ${p.player} - ${p.opponent}'
          : '$_label ${p.player} - ${p.opponent} / ${p.need}',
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
              size: _chip,
              painter: _MedalPainter(
                progress: p,
                burst: _lock.value,
                lead: _lead.value,
              ),
              child: SizedBox.fromSize(
                size: _chip,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: _chip.width - 6,
                      height: 13,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          _title,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                            color: ink,
                          ),
                        ),
                      ),
                    ),
                    // Toujours sur une ligne, même avec un grand texte (#2340).
                    SizedBox(
                      width: _chip.width - 6,
                      height: 19,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: _value(ink),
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
    final box = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(10),
    );
    Paint stroke(Color color, double width) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..color = color;

    // Rayons et onde dorés au verrouillage.
    if (burst > 0 && burst < 1) {
      final gold = stroke(ComicPalette.gold.withValues(alpha: 1 - burst), 3);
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
      canvas.drawRRect(box.inflate(2), stroke(_colorOf(leader), 3));
      if (lead > 0 && lead < 1) {
        canvas.drawRRect(
          box.inflate(12 * lead),
          stroke(_colorOf(leader).withValues(alpha: 1 - lead), 4 * (1 - lead)),
        );
      }
    }

    canvas.drawRRect(
      box,
      Paint()..color = owner == null ? ComicPalette.paper : _colorOf(owner),
    );
    canvas.drawRRect(
      box,
      stroke(owner == null ? ComicPalette.ink : ComicPalette.gold, 2),
    );
    if (owner != null || progress.need == 0) return;

    // Duel : bleu avance depuis la gauche, rouge depuis la droite.
    final y = size.height - 3.5;
    final half = size.width / 2 - 7;
    for (final p in Player.values) {
      final share = math.min(1.0, progress.of(p) / progress.need);
      if (share == 0) continue;
      final mine = p == Player.player;
      final x = mine ? 7.0 : size.width - 7;
      canvas.drawLine(
        Offset(x, y),
        Offset(x + (mine ? half : -half) * share, y),
        stroke(_colorOf(p), 3),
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
