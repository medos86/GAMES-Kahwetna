part of '../main_menu_screen.dart';

class _Header extends StatelessWidget {
  const _Header({
    required this.difficulty,
    required this.screen,
    required this.onBack,
    this.profile,
    this.onProfileTap,
    this.onStats,
    this.onFriends,
    this.pendingRequests = 0,
    this.wallet,
    this.onIdentityTap,
  });

  /// Ouvre le Profil (issue #2141) : tap sur l'avatar ou le pseudo de la pastille.
  final VoidCallback? onIdentityTap;

  /// Solde affiché dans le bloc profil (issue #1934). Null : pas de pièces affichées.
  final WalletSource? wallet;

  /// Demandes d'ami reçues en attente, affichées en pastille sur Amis (#1847).
  final int pendingRequests;

  final Difficulty difficulty;
  final _MenuScreen screen;
  final VoidCallback onBack;
  final PlayerProfile? profile;

  /// Ouvre le Portefeuille (issue #1934) ; le changement d'avatar reste dans Paramètres.
  final VoidCallback? onProfileTap;

  /// Statistiques du jeu choisi : affiché en haut à droite sur l'écran de niveau.
  final VoidCallback? onStats;

  /// Ouvre l'écran Amis (#1815) : bouton à côté de Paramètres, sur l'écran principal.
  final VoidCallback? onFriends;

  @override
  Widget build(BuildContext context) {
    // Pastille sur l'écran principal (#1960, #2141) : avatar + pseudo, puis pièces.
    final showBalance = screen == _MenuScreen.menu && wallet != null;
    return Row(
      // Menu : boutons alignés sur la carte profil, les pièces dessous.
      crossAxisAlignment: showBalance
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.center,
      children: [
        // Pastille de solde à gauche, dans la place libre (Expanded, sans Spacer).
        if (showBalance)
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: CoinBalancePill(
                wallet: wallet,
                name: profile?.name,
                avatarId: profile?.avatarId,
                onProfileTap: onIdentityTap,
                onTap: onProfileTap ?? () {},
              ),
            ),
          ),
        if (showBalance) const SizedBox(width: 12),
        if (screen != _MenuScreen.menu)
          // Même pastille BD que le retour des autres écrans (Amis, Paramètres…).
          if (kComicMenu)
            Pressable(
              sound: Sfx.uiClick,
              semanticLabel: Strings.menuBackToGames,
              pressedScale: 0.92,
              onTap: onBack,
              child: ExcludeSemantics(
                child: ComicNavPill(label: Strings.menuBack),
              ),
            )
          else
            _GlassButton(
              onTap: onBack,
              semanticLabel: Strings.menuBackToGames,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.arrow_back, size: 20),
                  SizedBox(width: 8),
                  Text(
                    Strings.menuBack,
                    style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
                  ),
                ],
              ),
            ),
        if (!showBalance) Spacer(),
        if (onStats != null) ...[
          _ComicSettingsButton(
            icon: Icons.bar_chart,
            semanticLabel: t('menuStatsLabel'),
            onTap: onStats!,
          ),
          const SizedBox(width: 10),
        ],
        // Amis (#1815) : même case BD que Paramètres, juste à sa gauche.
        if (onFriends != null) ...[
          // Pastille (#1847) : nombre de demandes d'ami reçues en attente.
          Stack(
            clipBehavior: Clip.none,
            children: [
              _ComicSettingsButton(
                key: Key('menu-friends'),
                icon: Icons.group,
                semanticLabel: t('menuFriendsLabel'),
                onTap: onFriends!,
              ),
              if (pendingRequests > 0)
                Positioned(
                  top: -6,
                  right: -6,
                  child: Container(
                    key: const Key('menu-friends-badge'),
                    constraints: const BoxConstraints(
                      minWidth: 22,
                      minHeight: 22,
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 5),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: ComicPalette.red,
                      borderRadius: BorderRadius.circular(11),
                      border: Border.all(color: ComicPalette.ink, width: 2),
                    ),
                    child: Text(
                      '$pendingRequests',
                      style: const TextStyle(
                        fontFamily: 'Bangers',
                        fontSize: 14,
                        color: ComicPalette.white,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 10),
        ],
        // Configuration, au style bande dessinée, à droite du bouton Statistiques.
        _ComicSettingsButton(
          semanticLabel: Strings.menuOpenSettings,
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
          ),
        ),
      ],
    );
  }
}

/// Bouton en style BD : case jaune, contour d'encre épais,
/// ombre décalée franche, icône en encre. Par défaut : configuration.
class _ComicSettingsButton extends StatelessWidget {
  const _ComicSettingsButton({
    super.key,
    required this.onTap,
    required this.semanticLabel,
    this.icon = Icons.settings,
  });

  final VoidCallback onTap;
  final String semanticLabel;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      sound: Sfx.uiClick,
      semanticLabel: semanticLabel,
      onTap: onTap,
      pressedScale: 0.9,
      child: Container(
        width: 52,
        height: 52,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: ComicPalette.yellow,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: ComicPalette.ink, width: 3),
          boxShadow: const [
            BoxShadow(
              color: ComicPalette.ink,
              offset: Offset(3, 3),
              blurRadius: 0,
            ),
          ],
        ),
        child: Icon(icon, size: 28, color: ComicPalette.ink),
      ),
    );
  }
}

/// Bouton « verre dépoli » (fond sombre translucide, bordure blanche).
class _GlassButton extends StatelessWidget {
  const _GlassButton({
    required this.child,
    required this.onTap,
    required this.semanticLabel,
  });

  final Widget child;
  final VoidCallback onTap;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    if (kComicMenu) {
      // Pastille BD jaune, contour d'encre, ombre décalée (même style que Paramètres).
      return Pressable(
        sound: Sfx.uiClick,
        semanticLabel: semanticLabel,
        onTap: onTap,
        pressedScale: 0.92,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
          child: ComicPanel(
            color: ComicNavPill.fill,
            outlineColor: ComicNavPill.outline,
            radius: 14,
            shadowOffset: const Offset(3, 3),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: IconTheme.merge(
              data: const IconThemeData(color: ComicPalette.ink, size: 20),
              child: DefaultTextStyle.merge(
                style: const TextStyle(
                  fontFamily: 'Bangers',
                  fontSize: 18,
                  letterSpacing: 0.8,
                  color: ComicPalette.ink,
                ),
                child: child,
              ),
            ),
          ),
        ),
      );
    }
    return Pressable(
      sound: Sfx.uiClick,
      semanticLabel: semanticLabel,
      onTap: onTap,
      pressedScale: 0.92,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Container(
            constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: const Color(0xA610254C),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0x59FFFFFF)),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x4D000000),
                  offset: Offset(0, 4),
                  blurRadius: 12,
                ),
              ],
            ),
            child: DefaultTextStyle.merge(
              style: const TextStyle(color: _ceramic),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

/// Titre BD « Igua Fans » : couleurs qui tournent en boucle et léger balancement.
/// La pastille tagline n'est plus affichée sur l'écran principal (#1383).
class MenuTitleBlock extends StatefulWidget {
  const MenuTitleBlock({super.key, required this.vw, required this.sm});

  final double vw;
  final bool sm;

  /// Couleurs parcourues par le titre, dans l'ordre, en boucle.
  static const List<Color> palette = [
    ComicPalette.yellow,
    ComicPalette.orange,
    ComicPalette.red,
    ComicPalette.gold,
  ];

  /// Couleur du titre pour une position `t` du cycle (0 à 1, bouclé).
  /// Fondu linéaire d'une couleur de la palette à la suivante.
  static Color colorAt(double t) {
    final scaled = (t % 1.0) * palette.length;
    final i = scaled.floor();
    return Color.lerp(
      palette[i % palette.length],
      palette[(i + 1) % palette.length],
      scaled - i,
    )!;
  }

  @override
  State<MenuTitleBlock> createState() => _MenuTitleBlockState();
}

class _MenuTitleBlockState extends State<MenuTitleBlock>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  )..repeat();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  /// Titre BD : Bangers à contour d'encre, couleur de remplissage variable.
  Widget _comicTitle(double size, Color fill) {
    final base = TextStyle(
      fontFamily: 'Bangers',
      fontSize: size,
      height: 1,
      letterSpacing: 1,
    );
    return Stack(
      alignment: Alignment.center,
      children: [
        Text(
          kAppName,
          style: base.copyWith(
            foreground: Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = size * 0.12
              ..strokeJoin = StrokeJoin.round
              ..color = ComicPalette.ink,
          ),
        ),
        Text(kAppName, style: base.copyWith(color: fill)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    // font-size: clamp(2.6rem, 11vw, 5.5rem)
    final titleSize = math.min(math.max(41.6, 0.11 * widget.vw), 88.0);
    if (!kComicMenu) {
      return Text(
        kAppName,
        style: TextStyle(
          fontFamily: 'BowlbyOneSC',
          fontSize: titleSize,
          height: 1,
          letterSpacing: -0.05 * titleSize,
          color: _ceramic,
          shadows: const [
            Shadow(offset: Offset(0, 5), color: Color(0xFF173A79)),
            Shadow(
              offset: Offset(0, 9),
              blurRadius: 18,
              color: Color(0x610B1C44),
            ),
          ],
        ),
      );
    }
    // Titre calme (#2184) : pas de balancement, seule la couleur reste animée.
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, _) =>
          _comicTitle(titleSize, MenuTitleBlock.colorAt(_ctrl.value)),
    );
  }
}
