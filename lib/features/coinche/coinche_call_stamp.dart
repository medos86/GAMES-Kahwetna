// Animation BD des annonces de la Belote : passe, valeur, contre (#2102).
import 'coinche_bid_summary.dart';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../game/coinche.dart';
import 'coinche_card_view.dart';
import 'coinche_controller.dart';

const _frameColor = Color(0xFF15111A);
const _creamColor = Color(0xFFFFF8E7);
const _inkColor = Color(0xFF20284B);
const _redColor = Color(0xFFE63946);

/// Libellé court d'une annonce, affiché sur la place et dans le tampon.
String coincheCallLabel(BidAction call) => switch (call) {
      PassBid() => 'Passe',
      ContreBid() => 'Contre !',
      SurcoincheBid() => 'Surcoinche !',
      ValueBid(:final value, :final mode) =>
        '${coincheValueText(value)} ${coincheSuitSymbol(mode)}',
    };

/// Position du tampon d'une annonce, près de la place de son auteur (#2102).
Alignment coincheCallStampAlignment(Seat seat) => switch (seat) {
      Seat.north => const Alignment(0, -0.5),
      Seat.west => const Alignment(-0.6, -0.1),
      Seat.east => const Alignment(0.6, -0.1),
      Seat.south => const Alignment(0.55, 0.7),
    };

/// Opacité du tampon à la fraction [t] de l'animation : pleine, puis effacée.
double _fadeAt(double t) {
  if (t < 0.8) return 1.0;
  return math.min(1.0, math.max(0.0, (1 - t) / 0.2));
}

/// Tampon BD d'une annonce : surgit avec un léger rebond, puis s'efface (#2102).
class CoincheCallStamp extends StatelessWidget {
  const CoincheCallStamp({super.key, required this.action});

  final BidAction action;

  @override
  Widget build(BuildContext context) {
    final color = switch (action) {
      ValueBid(:final mode) => coincheSuitColor(mode),
      ContreBid() || SurcoincheBid() => _redColor,
      PassBid() => _inkColor,
    };
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: CoincheController.callFxDuration,
      builder: (context, t, child) {
        final pop = Curves.elasticOut.transform(math.min(t / 0.3, 1.0));
        final fade = _fadeAt(t);
        return Opacity(
          opacity: fade,
          child: Transform.rotate(
            angle: -0.06,
            child: Transform.scale(scale: 0.3 + 0.7 * pop, child: child),
          ),
        );
      },
      child: Container(
        key: const Key('coincheCallStamp'),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: _creamColor,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: _frameColor, width: 3),
          boxShadow: const [
            BoxShadow(color: _frameColor, offset: Offset(3, 3)),
          ],
        ),
        child: Text(
          coincheCallLabel(action),
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.w900,
            fontSize: 16,
          ),
        ),
      ),
    );
  }
}
