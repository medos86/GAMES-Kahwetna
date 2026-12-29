import 'package:flutter/material.dart';

import '../../../core/i18n/app_language.dart';
import '../../../core/stats/game_record.dart';
import '../../../core/theme/comic_palette.dart';
import 'outcome.dart';

/// Forme récente (#2350) : les dernières parties, de la plus ancienne à la plus
/// récente. Un appui sur une pastille donne le détail.
class RecentForm extends StatefulWidget {
  const RecentForm({super.key, required this.records, this.count = 10});

  final List<GameRecord> records;
  final int count;

  @override
  State<RecentForm> createState() => _RecentFormState();
}

class _RecentFormState extends State<RecentForm> {
  int? _selected;

  @override
  void didUpdateWidget(RecentForm old) {
    super.didUpdateWidget(old);
    if (old.records.length != widget.records.length) _selected = null;
  }

  static String _detail(GameRecord r) {
    final d = r.playedAt;
    final date = '${d.day.toString().padLeft(2, '0')}/'
        '${d.month.toString().padLeft(2, '0')}';
    final kind = t(GameOutcomeKind.of(r).labelKey);
    return r.abandoned ? '$date · $kind' : '$date · $kind · ${r.score} pts';
  }

  @override
  Widget build(BuildContext context) {
    final all = widget.records;
    final last = all.length > widget.count
        ? all.sublist(all.length - widget.count)
        : all;
    final selected = _selected;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Toujours sur une seule ligne, même sur un petit écran.
        Row(
          children: [
            for (var i = 0; i < widget.count; i++)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: i < last.length
                        ? _dot(i, GameOutcomeKind.of(last[i]))
                        : null,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          selected == null || selected >= last.length
              ? t('statsFormHint')
              : _detail(last[selected]),
          style: const TextStyle(color: ComicPalette.ink, fontSize: 12),
        ),
      ],
    );
  }

  Widget _dot(int i, GameOutcomeKind kind) {
    return Semantics(
      button: true,
      label: t(kind.labelKey),
      child: GestureDetector(
        key: Key('stats-form-$i'),
        onTap: () => setState(() => _selected = i),
        child: Container(
          decoration: BoxDecoration(
            color: kind.color,
            shape: BoxShape.circle,
            border: Border.all(
              color: ComicPalette.ink,
              width: _selected == i ? 3 : 1.5,
            ),
          ),
          child: Icon(kind.icon, size: 14, color: ComicPalette.ink),
        ),
      ),
    );
  }
}
