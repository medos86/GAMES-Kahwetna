import 'package:flutter/material.dart';

import '../../core/strings.dart';
import '../../core/theme/comic_palette.dart';
import '../../core/wallet/entry_pricing.dart';
import '../../core/wallet/wallet_source.dart';
import '../../widgets/comic_button.dart';
import 'entry_cost_panel.dart';

/// Choix d'une partie en ligne : objectif, puis qui paie, puis coût et « Jouer ».
class EntryChoice {
  const EntryChoice({required this.target, required this.payAll});

  final int target;
  final bool payAll;
}

class EntryChoicePanel extends StatefulWidget {
  const EntryChoicePanel({
    super.key,
    required this.gameId,
    required this.wallet,
    required this.onConfirm,
    this.watchAd,
  });

  final String gameId;
  final WalletSource wallet;
  final ValueChanged<EntryChoice> onConfirm;

  /// Pub récompensée (par défaut : le service partagé).
  final Future<bool> Function()? watchAd;

  @override
  State<EntryChoicePanel> createState() => _EntryChoicePanelState();
}

class _EntryChoicePanelState extends State<EntryChoicePanel> {
  late final List<int> _targets = entryTargetsFor(widget.gameId);
  late int _target = _targets.isEmpty ? 0 : _targets.first;
  // Défaut : l'invitant paie toute la partie ; l'invité joue même à 0 pièce.
  bool _payAll = false;

  @override
  Widget build(BuildContext context) {
    final amount = entryPayerAmount(widget.gameId, _target, payAll: _payAll);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          Strings.entryTargetLabel,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontFamily: 'Nunito',
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: ComicPalette.ink,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            for (final target in _targets)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: ComicButton(
                    key: ValueKey('target-$target'),
                    label: '$target ${Strings.entryPoints}',
                    variant: target == _target
                        ? ComicButtonVariant.primary
                        : ComicButtonVariant.white,
                    onPressed: () => setState(() => _target = target),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: ComicButton(
                  key: const ValueKey('pay-all'),
                  label: Strings.entryPayAll,
                  variant: _payAll
                      ? ComicButtonVariant.primary
                      : ComicButtonVariant.white,
                  onPressed: () => setState(() => _payAll = true),
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: ComicButton(
                  key: const ValueKey('pay-share'),
                  label: Strings.entryPayShare,
                  variant: _payAll
                      ? ComicButtonVariant.white
                      : ComicButtonVariant.primary,
                  onPressed: () => setState(() => _payAll = false),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        EntryCostPanel(
          wallet: widget.wallet,
          cost: amount,
          watchAd: widget.watchAd,
          onPlay: () =>
              widget.onConfirm(EntryChoice(target: _target, payAll: _payAll)),
        ),
      ],
    );
  }
}
