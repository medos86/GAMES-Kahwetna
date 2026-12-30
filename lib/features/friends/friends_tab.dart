import 'package:flutter/material.dart';

import '../../core/i18n/app_language.dart';
import '../../core/theme/comic_palette.dart';
import '../../core/wallet/wallet_source.dart';
import '../../core/wallet/wallet_state.dart';
import '../wallet/watch_ad_for_coins.dart';
import '../../widgets/comic/comic_panel.dart';
import '../../widgets/comic_button.dart';
import '../../widgets/pseudo_tag_text.dart';

/// Onglet « Amis » de l'écran Amis (issue #1741) : liste en direct des amis,
/// avec un bouton pour défier (si [onInvite] est fourni) et un bouton pour
/// retirer un ami. Sans amis, un message d'aide s'affiche.
class FriendsTab extends StatelessWidget {
  const FriendsTab({
    super.key,
    required this.friends,
    this.onRemove,
    this.onInvite,
    this.nameOf,
    this.tagOf,
    this.wallet,
    this.entryCost,
  });

  /// Coût affiché à côté de Défier : celui du dernier choix (objectif, payeur). Null : 10 pièces.
  final int? entryCost;

  /// Solde (#2089) : affiche le prix d'une partie à côté de Défier, et un
  /// message « regardez une vidéo » si le solde ne suffit pas. Null : rien.
  final WalletSource? wallet;

  /// Pseudo d'un ami (issue #1802). Null ou pseudo inconnu : « Joueur ».
  final Future<String?> Function(String uid)? nameOf;

  /// Tag affiché sous le pseudo. Null : pas de tag.
  final Future<String?> Function(String uid)? tagOf;

  /// Flux des identifiants amis (voir FriendGraph.friendsOf).
  final Stream<List<String>> friends;

  /// Appelé quand le joueur retire l'ami [friendUid]. Null : pas de bouton Retirer (#1817).
  final ValueChanged<String>? onRemove;

  /// Appelé quand le joueur défie l'ami [friendUid]. Null : pas de bouton.
  final ValueChanged<String>? onInvite;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<String>>(
      stream: friends,
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(
            child: CircularProgressIndicator(key: Key('friends-loading')),
          );
        }
        final list = snapshot.data!;
        if (list.isEmpty) {
          return const Center(
            key: Key('friends-empty'),
            child: Text(
              "Pas encore d'amis. Partagez votre code pour en ajouter.",
              textAlign: TextAlign.center,
            ),
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: list.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            final uid = list[index];
            return _FriendRow(
              uid: uid,
              nameOf: nameOf,
              tagOf: tagOf,
              onRemove: onRemove == null ? null : () => onRemove!(uid),
              onInvite: onInvite == null ? null : () => onInvite!(uid),
              wallet: wallet,
              entryCost: entryCost,
            );
          },
        );
      },
    );
  }
}

class _FriendRow extends StatefulWidget {
  const _FriendRow({
    required this.uid,
    required this.onRemove,
    this.nameOf,
    this.tagOf,
    this.onInvite,
    this.wallet,
    this.entryCost,
  });

  final WalletSource? wallet;
  final int? entryCost;
  final String uid;
  final Future<String?> Function(String uid)? nameOf;
  final Future<String?> Function(String uid)? tagOf;
  final VoidCallback? onRemove;
  final VoidCallback? onInvite;

  @override
  State<_FriendRow> createState() => _FriendRowState();
}

class _FriendRowState extends State<_FriendRow> {
  /// Pseudo lu une seule fois par ligne : une reconstruction ne relance pas la lecture
  /// (sinon « Joueur » réapparaît à chaque rafraîchissement de la liste, issue #1865).
  late Future<String?>? _name = widget.nameOf?.call(widget.uid);
  late Future<String?>? _tag = widget.tagOf?.call(widget.uid);

  @override
  void didUpdateWidget(covariant _FriendRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.uid != widget.uid) {
      _name = widget.nameOf?.call(widget.uid);
      _tag = widget.tagOf?.call(widget.uid);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Style BD (#1816) : case de papier, contour d'encre, boutons Bangers.
    return ComicPanel(
      key: const Key('friend-row'),
      shadowOffset: const Offset(3, 3),
      radius: 12,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FutureBuilder<String?>(
                  future: _name,
                  builder: (context, snapshot) {
                    final name = snapshot.data;
                    return Text(
                      name == null || name.isEmpty
                          ? t('friendDefaultName')
                          : name,
                      key: const Key('friend-name'),
                      style: const TextStyle(
                        fontFamily: 'Bangers',
                        fontSize: 20,
                        letterSpacing: 0.8,
                        color: ComicPalette.ink,
                      ),
                    );
                  },
                ),
                FutureBuilder<String?>(
                  future: _tag,
                  builder: (context, snapshot) {
                    final tag = snapshot.data;
                    return tag == null
                        ? const SizedBox.shrink()
                        : PseudoTagText(tag: tag);
                  },
                ),
              ],
            ),
          ),
          if (widget.onInvite != null)
            _ChallengeAction(
              wallet: widget.wallet,
              onInvite: widget.onInvite!,
              cost: widget.entryCost,
            ),
          if (widget.onRemove != null) ...[
            const SizedBox(width: 12),
            ComicButton(
              key: const Key('friend-remove'),
              label: t('friendRemove'),
              variant: ComicButtonVariant.neutral,
              onPressed: widget.onRemove,
            ),
          ],
        ],
      ),
    );
  }
}

/// Bouton Défier + prix (#2089). Sans solde connu : bouton seul.
/// Solde insuffisant : message « regardez une vidéo » qui ouvre la pub.
class _ChallengeAction extends StatelessWidget {
  const _ChallengeAction({required this.onInvite, this.wallet, this.cost});

  final VoidCallback onInvite;
  final WalletSource? wallet;
  final int? cost;

  @override
  Widget build(BuildContext context) {
    final button = _ChallengeIconButton(
      key: const Key('friend-invite'),
      semanticLabel: t('friendChallenge'),
      onTap: onInvite,
    );
    final source = wallet;
    if (source == null) return button;
    return StreamBuilder<WalletState>(
      stream: source.watch(),
      builder: (context, snapshot) {
        final state = snapshot.data ?? WalletState.empty;
        final price = cost ?? kEntryCostCoins;
        final enough = state.balance >= price;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            button,
            const SizedBox(height: 4),
            Text(
              '$price ${t('walletCoins')}',
              key: const Key('friend-cost'),
              style: const TextStyle(
                fontFamily: 'Bangers',
                fontSize: 14,
                color: ComicPalette.ink,
              ),
            ),
            if (!enough)
              GestureDetector(
                key: const Key('friend-watch-ad'),
                behavior: HitTestBehavior.opaque,
                onTap: () => watchAdForCoins(
                  context,
                  limitReached:
                      state.adsTodayOn(parisDayKey(DateTime.now())) >=
                      kDailyAdLimit,
                ),
                child: SizedBox(
                  width: 120,
                  child: Text(
                    t('friendNeedCoins'),
                    textAlign: TextAlign.end,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: ComicPalette.ink,
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Bouton défi sans texte : une cible dans une case BD jaune (icône seule).
class _ChallengeIconButton extends StatelessWidget {
  const _ChallengeIconButton({
    super.key,
    required this.semanticLabel,
    required this.onTap,
  });

  final String semanticLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          width: 48,
          height: 48,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: ComicPalette.gold,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: ComicPalette.ink, width: 3),
            boxShadow: const [
              BoxShadow(color: ComicPalette.ink, offset: Offset(0, 3)),
            ],
          ),
          child: const Icon(
            Icons.gps_fixed,
            color: ComicPalette.ink,
            size: 26,
            key: Key('friend-invite-icon'),
          ),
        ),
      ),
    );
  }
}
