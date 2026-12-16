import '../../core/app/app_identity.dart';
import 'dart:async';
import 'dart:ui' show ImageFilter;
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/audio/sounds.dart';
import '../../core/multiplayer/publish_local_name.dart';
import '../../core/theme/comic_palette.dart';
import '../../core/theme/game_style.dart';
import '../../widgets/comic/comic_panel.dart';
import '../../widgets/exit_guard.dart';
import '../../widgets/comic/halftone_overlay.dart';
import '../../widgets/fade_slide_in.dart';
import '../settings/profile_screen.dart';
import '../friends/invite_banner.dart';
import '../friends/invite_feed.dart';
import '../friends/live_friends_screen.dart';
import '../../core/multiplayer/invite_service.dart';
import '../settings/settings_screen.dart';
import '../../core/services/first_launch_profile.dart';
import '../../core/services/profile_store.dart';
import '../../widgets/profile_chip.dart';
import 'profile_setup_screen.dart';
import 'welcome_banner.dart';
import '../../widgets/pressable.dart';
import '../../widgets/texture_patterns.dart';
import '../../core/menu/menu_models.dart';
import '../../core/strings.dart';
import '../../core/services/ad_free_service.dart';
import '../../core/services/rewarded_video_service.dart';
import '../../core/services/saved_game_store.dart';
import '../../widgets/comic_button.dart';
import '../../widgets/resume_game.dart';
import '../../core/services/toast.dart';
import '../../widgets/game_safe_area.dart';
import 'main_menu/game_carousel.dart';
import 'online/chkobba_table_cards.dart';
import 'online/online_room_panel.dart';
import '../stats/game_stats_entry.dart';
import '../../core/i18n/app_language.dart';

part 'main_menu/menu_background.dart';
part 'main_menu/menu_header.dart';
part 'main_menu/menu_panels.dart';

// Couleurs fixes reprises du source (Tailwind -> hex).
const _ink = Color(0xFF15264D);
const _ceramic = Color(0xFFFFF8E7);
const _gold = Color(0xFFFFE16B);
const _shadowSoft = Color(0x47141630); // rgba(20,22,48,0.28)

/// Menu principal : liste des jeux, choix du niveau et du score, mode sans pub.
/// Porte MainMenu.tsx. `onPlay` reçoit la partie choisie (la navigation passe par lib/app/game_routes.dart).
class MainMenuScreen extends StatefulWidget {
  const MainMenuScreen({
    super.key,
    this.onPlay,
    this.invites,
    this.incomingRequests,
  });

  final void Function(LaunchRequest request)? onPlay;

  /// Invitations reçues (#1741). Null en test : aucun accès Firebase.
  final InviteFeed? invites;

  /// Demandes d'ami reçues, pour la pastille du bouton Amis (#1847).
  /// Null en test : aucun accès Firebase.
  final Stream<List<String>>? incomingRequests;

  @override
  State<MainMenuScreen> createState() => _MainMenuScreenState();
}

enum _MenuScreen { menu, difficulty }

class _MainMenuScreenState extends State<MainMenuScreen> {
  Difficulty _difficulty = Difficulty.facile;
  GameEntry _selected = gameEntries.first;

  /// Mode de la Chkobba choisi dans le menu : « automatique » ou « manuel ».
  String _chkobbaMode = 'automatique';

  /// Chkobba : « En ligne » sélectionné (panneau salle) ou « Solo » (réglages).
  bool _chkobbaOnline = false;

  /// Mode du Domino choisi dans le menu : « aide » (indice, pioche bloquée) ou « defi ».
  String _dominoMode = 'aide';

  // Jeu affiché dans le carrousel : sa couleur teinte le fond du menu.
  GameEntry _focused = gameEntries.first;
  int _target = gameEntries.first.defaultTarget;
  int _playerCount = 1;
  _MenuScreen _screen = _MenuScreen.menu;
  final AdFreeService _adFree = AdFreeService.instance;
  int _adFreeLeft = 0;
  Timer? _timer;
  PlayerProfile? _profile;

  /// Salle rejointe via une invitation, à ouvrir par le panneau en ligne (#1741).
  String? _openInviteCode;
  bool _justCreated = false;

  @override
  void initState() {
    super.initState();
    _loadProfile();
    // L'échéance conservée est relue au démarrage (main) ; ici on suit seulement le service.
    _adFreeLeft = _secondsLeft();
    _adFree.active.addListener(_syncAdFree);
    _startCountdown();
  }

  /// Premier lancement (#631) : l'écran de bienvenue demande le pseudo avant le menu,
  /// puis le profil est enregistré. Le bandeau de bienvenue suit (#544, #546).
  Future<void> _loadProfile() async {
    final setup = await ensureProfile();
    if (!mounted) return;
    var profile = setup.profile;
    var created = false;
    if (setup.created) {
      final named = await Navigator.of(context).push<PlayerProfile>(
        MaterialPageRoute<PlayerProfile>(
          fullscreenDialog: true,
          builder: (_) => ProfileSetupScreen(initial: setup.profile),
        ),
      );
      if (named != null) {
        await saveProfile(named);
        profile = named;
        created = true;
      }
    }
    unawaited(publishLocalName(profile.name));
    if (!mounted) return;
    setState(() {
      _profile = profile;
      _justCreated = created;
    });
  }

  /// Seul Chkobba a une salle ouvrable pour l'instant (#1741).
  List<FriendInvite> _chkobbaInvites(List<FriendInvite>? all) {
    if (all == null) return const [];
    return all.where((i) => i.game == 'chkobba').toList();
  }

  void _clearOpenInvite() {
    setState(() => _openInviteCode = null);
  }

  /// Accepte une invitation : rejoint la salle, puis le panneau l'ouvre (#1741).
  Future<void> _acceptInvite(FriendInvite invite) async {
    final feed = widget.invites;
    if (feed == null) return;
    final code = await feed.onAccept(invite, _profile?.name ?? '');
    if (!mounted || code == null) return;
    // Le panneau En ligne n'existe qu'à l'écran de difficulté de Chkobba : on l'y amène,
    // sinon la salle rejointe n'est jamais ouverte (la partie reste « lancée » côté ami).
    _showRoomCode(code);
  }

  /// Ouvre le panneau En ligne de Chkobba avec le code d'une salle (#1741, #1815).
  void _showRoomCode(String code) {
    final chkobba = gameEntries.firstWhere((g) => g.name == 'Chkobba');
    setState(() {
      _selected = chkobba;
      _target = chkobba.defaultTarget;
      _chkobbaOnline = true;
      _screen = _MenuScreen.difficulty;
      _openInviteCode = code;
    });
  }

  /// Écran Amis complet depuis le menu principal (#1815). Un code de salle
  /// renvoyé (défi accepté) ouvre le panneau En ligne de Chkobba.
  void _openFriends() {
    final screen = buildLiveFriendsScreen(
      (code) => Navigator.of(context).pop(code),
    );
    Navigator.of(context)
        .push<Object>(
      MaterialPageRoute<Object>(
        builder: (_) => FutureBuilder<Widget>(
          future: screen,
          builder: (context, snap) {
            if (snap.hasData) return snap.data!;
            if (snap.hasError) {
              return const Scaffold(
                body: Center(child: Text('Écran Amis indisponible')),
              );
            }
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          },
        ),
      ),
    )
        .then((code) {
      if (!mounted || code is! String) return;
      _showRoomCode(code);
    });
  }

  /// Ouvre seulement la section Profil (chip avatar + pseudo, bandeau « Modifier ») (#638).
  void _openProfile() {
    setState(() => _justCreated = false);
    Navigator.of(context)
        .push(
          MaterialPageRoute<void>(builder: (_) => const ProfileScreen()),
        )
        .then((_) => _refreshProfile());
  }

  Future<void> _refreshProfile() async {
    final profile = await loadProfile();
    if (!mounted) return;
    setState(() => _profile = profile);
  }

  @override
  void dispose() {
    _adFree.active.removeListener(_syncAdFree);
    _timer?.cancel();
    super.dispose();
  }

  int _secondsLeft() => (_adFree.remaining.inMilliseconds / 1000).ceil();

  /// Le service a changé d'état (activation ou expiration).
  void _syncAdFree() {
    if (!mounted) return;
    setState(() => _adFreeLeft = _secondsLeft());
    _startCountdown();
  }

  /// Active 30 minutes sans pub après une vidéo récompensée vue en entier (#1309).
  Future<void> _onAdFreeTap() async {
    final activated = await _adFree.activateAfterReward(
      RewardedVideoService.instance.watch,
    );
    if (!activated || !mounted) return;
    showToast(
      context,
      Strings.menuAdFreeToastTitle,
      description: Strings.menuAdFreeToastBody,
    );
  }

  /// Décompte d'une seconde, actif seulement tant qu'il reste du temps (comme le useEffect source).
  void _startCountdown() {
    _timer?.cancel();
    if (!_adFree.active.value) return;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _adFreeLeft = _secondsLeft());
      if (!_adFree.active.value) _timer?.cancel();
    });
  }

  Future<void> _selectGame(GameEntry game) async {
    if (!game.available) {
      showToast(
        context,
        '${game.name} arrive bientôt !',
        description: Strings.menuComingSoonBody,
      );
      return;
    }
    final key = savedGameKeys[game.route];
    if (key != null) {
      const store = SharedPreferencesSavedGameStore();
      final saved = await store.load(key);
      if (!mounted) return;
      if (saved != null) {
        final resume = await showConfirmDialog(
          context,
          title: Strings.resumeTitle,
          body: Strings.resumeBody,
          cancelLabel: Strings.resumeNew,
          confirmLabel: Strings.resumeContinue,
          confirmVariant: ComicButtonVariant.primary,
        );
        if (!mounted) return;
        if (resume == null) return;
        if (resume == true) {
          markResumeConfirmed(key);
          final prefs = await SharedPreferences.getInstance();
          setState(() {
            _selected = game;
            _difficulty = difficultyFromPrefs(
              prefs.getString(_difficultyPrefKey(key)),
            );
            _target = targetFromPrefs(game, prefs.getInt(_targetPrefKey(key)));
          });
          _launch();
          return;
        }
        // « Nouvelle partie » efface la sauvegarde sans second écran (#410).
        await store.clear(key);
      }
    }
    // Difficulté et score cible mémorisés par jeu (#113), proposés à la prochaine ouverture.
    final prefs = key == null ? null : await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _selected = game;
      _difficulty = difficultyFromPrefs(
        prefs?.getString(_difficultyPrefKey(key!)),
      );
      _target = targetFromPrefs(
        game,
        prefs?.getInt(_targetPrefKey(key!)),
      );
      _screen = _MenuScreen.difficulty;
    });
  }

  static String _difficultyPrefKey(String key) => 'kahwetne-difficulty-$key';
  static String _targetPrefKey(String key) => 'kahwetne-target-$key';

  /// Ouvre les statistiques du jeu choisi (bouton en haut à droite du niveau).
  void _openSelectedStats() {
    openGameStats(
      context,
      game: statsGameIdFor(_selected.route) ?? 'rami',
      title: _selected.name,
    );
  }

  void _launch() {
    final key = savedGameKeys[_selected.route];
    final chosen = _difficulty;
    if (key != null) {
      unawaited(
        SharedPreferences.getInstance().then(
          (prefs) => prefs.setString(_difficultyPrefKey(key), chosen.name),
        ),
      );
      unawaited(
        SharedPreferences.getInstance().then(
          (prefs) => prefs.setInt(_targetPrefKey(key), _target),
        ),
      );
    }
    final isDomino = _selected.name == 'Domino';
    widget.onPlay?.call(
      LaunchRequest(
        game: _selected,
        difficulty: _difficulty,
        target: _target,
        players: _playerCount,
        mode: isDomino ? _dominoMode : _chkobbaMode,
      ),
    );
    // Au retour du jeu (bouton Menu), on revient à la liste des jeux (#365).
    setState(() {
      _screen = _MenuScreen.menu;
      _difficulty = Difficulty.facile;
    });
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.sizeOf(context);
    final vw = screenSize.width;
    final sm = vw >= 640; // breakpoint sm de Tailwind
    final md = vw >= 768;

    return PopScope(
      // Retour système : d'abord revenir de l'écran de difficulté, puis demander confirmation avant de fermer l'app (#117).
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (_screen == _MenuScreen.difficulty) {
          setState(() {
            _difficulty = Difficulty.facile;
            _screen = _MenuScreen.menu;
          });
          return;
        }
        final leave = await showLeaveDialog(
          context,
          title: Strings.exitAppTitle,
          body: Strings.exitAppBody,
        );
        if (leave == true) await SystemNavigator.pop();
      },
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1,
        child: Scaffold(
          backgroundColor: const Color(0xFF2BB8EA),
          body: Stack(
            children: [
              // Chkobba (écran de niveau) : dégradé vertical, sans photo (#1869).
              if (_isBdChkobbaSetup)
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: GameStyle.current.chkobbaGradient,
                      ),
                    ),
                  ),
                )
              else
                _Background(
                  difficulty: _difficulty,
                  imageAsset: _screen == _MenuScreen.difficulty
                      ? _selected.backgroundAsset
                      : kMenuBackgroundAsset,
                ),
              if (_screen == _MenuScreen.menu)
                MoodTint(color: _focused.gradientFrom),
              // Trame de points du menu : radial-gradient(#17203f 1.2px) 7px, opacité 0.07.
              const Positioned.fill(
                child: IgnorePointer(
                  child: DotPattern(
                    spacing: 7,
                    radius: 1.2,
                    color: Color(0x1217203F),
                  ),
                ),
              ),
              // Bandeau de bienvenue en superposition : il ne pousse pas la mise en page (#546).
              if (_justCreated && _profile != null)
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 24,
                  child: WelcomeBanner(
                    name: _profile!.name,
                    onEdit: _openProfile,
                  ),
                ),
              GameSafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(0, 16, 0, 16),
                  child: LayoutBuilder(
                    builder: (context, c) {
                      final contentWidth = math.min(640.0, c.maxWidth);
                      final padding = sm ? 28.0 : 16.0;
                      return Align(
                        alignment: Alignment.topCenter,
                        child: SizedBox(
                          width: contentWidth,
                          height: c.maxHeight,
                          child: Padding(
                            padding: EdgeInsets.symmetric(horizontal: padding),
                            child: Column(
                              children: [
                                StreamBuilder<List<String>>(
                                  stream: widget.incomingRequests,
                                  builder: (context, snap) => _Header(
                                    difficulty: _difficulty,
                                    screen: _screen,
                                    onBack: () => setState(() {
                                      _difficulty = Difficulty.facile;
                                      _screen = _MenuScreen.menu;
                                    }),
                                    profile: _profile,
                                    onProfileTap: _openProfile,
                                    onFriends: _screen == _MenuScreen.menu
                                        ? _openFriends
                                        : null,
                                    onStats: _screen == _MenuScreen.difficulty
                                        ? _openSelectedStats
                                        : null,
                                    pendingRequests: snap.data?.length ?? 0,
                                  ),
                                ),
                                Expanded(
                                  child: _screen == _MenuScreen.menu
                                      ? _buildMenu(vw: vw, sm: sm, md: md)
                                      : _buildDifficulty(vw: vw, sm: sm),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              // Invitation reçue : bandeau en haut, peint en dernier pour rester
              // au-dessus des boutons et des titres (#1741).
              if (widget.invites != null)
                Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  child: SafeArea(
                    bottom: false,
                    child: StreamBuilder<List<FriendInvite>>(
                      stream: widget.invites!.stream,
                      builder: (context, snapshot) {
                        // Seul Chkobba a une salle ouvrable pour l'instant.
                        return InviteBanner(
                          invites: _chkobbaInvites(snapshot.data),
                          now: DateTime.now(),
                          onAccept: _acceptInvite,
                          onDecline: (invite) {
                            widget.invites!.onDecline(invite);
                          },
                        );
                      },
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------- Écran 1 : liste des jeux ----------

  Widget _buildMenu({required double vw, required bool sm, required bool md}) {
    return Column(
      children: [
        SizedBox(height: sm ? 16 : 12),
        FadeSlideIn(
          offset: const Offset(0, -0.1),
          child: Transform.rotate(
            angle: -2 * math.pi / 180,
            child: MenuTitleBlock(vw: vw, sm: sm),
          ),
        ),
        SizedBox(height: sm ? 16 : 12),
        Expanded(
          child: GameCarousel(
            // Au retour d'un jeu, le carrousel reprend le dernier jeu ouvert (#946).
            initialGame: _focused,
            onSelect: _selectGame,
            onChanged: (game) => setState(() => _focused = game),
          ),
        ),
        const SizedBox(height: 12),
        // Issue #473 : le bouton est gratuit et toujours visible tant que le mode n'est pas actif.
        _AdFreeButton(
          sm: sm,
          secondsLeft: _adFreeLeft,
          onTap: _onAdFreeTap,
        ),
      ],
    );
  }

  // ---------- Écran 2 : niveau et score ----------

  /// Vrai sur l'écran de niveau de la Chkobba : rendu BD dédié (#1869).
  bool get _isBdChkobbaSetup =>
      _screen == _MenuScreen.difficulty && _selected.name == 'Chkobba';

  Widget _buildDifficulty({required double vw, required bool sm}) {
    if (_selected.name == 'Chkobba') return _buildChkobbaSetup(sm: sm);
    final wide = vw >= 540;
    final scoreOptions = _selected.targets;
    final isChkobba = _selected.name == 'Chkobba';
    final isDomino = _selected.name == 'Domino';
    final difficultyLabel =
        difficultyOptions.firstWhere((o) => o.difficulty == _difficulty).label;
    final label = difficultyLabel;

    return LayoutBuilder(
      builder: (context, c) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: c.maxHeight),
          child: IntrinsicHeight(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(height: sm ? 28 : 20),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 672),
                  child: _GlassPanel(
                    difficulty: _difficulty,
                    radius: 28,
                    padding: EdgeInsets.all(sm ? 20 : 12),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (isChkobba) ...[
                          _sectionLabel('Type de partie'),
                          const SizedBox(height: 8),
                          ChkobbaTableCards(
                            online: _chkobbaOnline,
                            onChanged: (online) =>
                                setState(() => _chkobbaOnline = online),
                          ),
                          const SizedBox(height: 16),
                        ],
                        // Panneau en ligne gardé monté (masqué hors « En ligne ») :
                        // bascule Solo/En ligne sans rechargement ni flash du panneau.
                        if (isChkobba)
                          Offstage(
                            offstage: !_chkobbaOnline,
                            child: OnlineRoomPanel(
                              openRoomCode: _openInviteCode,
                              onRoomOpened: _clearOpenInvite,
                            ),
                          ),
                        if (!(isChkobba && _chkobbaOnline)) ...[
                          _sectionLabel(Strings.menuDifficultyTitle),
                          const SizedBox(height: 8),
                          _difficultyRow(wide: wide),
                          if (isChkobba || isDomino) ...[
                            const SizedBox(height: 16),
                            _sectionLabel('Mode de jeu'),
                            const SizedBox(height: 8),
                            _modeRow(),
                          ],
                          if (!_selected.isLudo && scoreOptions.isNotEmpty) ...[
                            const SizedBox(height: 16),
                            _sectionLabel(Strings.menuScoreSection),
                            const SizedBox(height: 8),
                            _scoreRow(scoreOptions),
                          ],
                          if (_selected.isLudo) ...[
                            const SizedBox(height: 16),
                            _sectionLabel(Strings.menuHumanPlayersCount),
                            const SizedBox(height: 8),
                            _playerRow(),
                            const SizedBox(height: 8),
                            Text(
                              Strings.menuAiSeatsNote,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: Color(0x99FFFFFF),
                              ),
                            ),
                          ],
                          const SizedBox(height: 16),
                          _LaunchButton(label: label, sm: sm, onTap: _launch),
                        ],
                      ],
                    ),
                  ),
                ),
                SizedBox(height: sm ? 28 : 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Écran de niveau de la Chkobba en style BD : pas de panneau, boutons comic,
  /// peu de texte. Source des autres jeux (#1869).
  Widget _buildChkobbaSetup({required bool sm}) {
    final scoreOptions = _selected.targets;
    return LayoutBuilder(
      builder: (context, c) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: c.maxHeight),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: sm ? 28 : 20,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Solo / En ligne.
                    Row(
                      children: [
                        Expanded(
                          child: _bdChoice(
                            label: 'Solo',
                            icon: Icons.person,
                            active: !_chkobbaOnline,
                            onTap: () => setState(() => _chkobbaOnline = false),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _bdChoice(
                            label: 'En ligne',
                            icon: Icons.wifi,
                            active: _chkobbaOnline,
                            onTap: () => setState(() => _chkobbaOnline = true),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    // Panneau en ligne gardé monté (bascule sans rechargement).
                    Offstage(
                      offstage: !_chkobbaOnline,
                      child: OnlineRoomPanel(
                        openRoomCode: _openInviteCode,
                        onRoomOpened: _clearOpenInvite,
                      ),
                    ),
                    Offstage(
                      offstage: _chkobbaOnline,
                      child: Column(
                        children: [
                          // Niveau de l'IA.
                          Row(
                            children: [
                              for (var i = 0;
                                  i < difficultyOptions.length;
                                  i++) ...[
                                if (i > 0) const SizedBox(width: 12),
                                Expanded(
                                  child: _bdChoice(
                                    label: difficultyOptions[i].label,
                                    icon: difficultyOptions[i].icon,
                                    active: _difficulty ==
                                        difficultyOptions[i].difficulty,
                                    onTap: () => setState(
                                      () => _difficulty =
                                          difficultyOptions[i].difficulty,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 16),
                          // Mode de jeu.
                          Row(
                            children: [
                              Expanded(
                                child: _bdChoice(
                                  label: 'Automatique',
                                  icon: Icons.bolt,
                                  active: _chkobbaMode == 'automatique',
                                  onTap: () => setState(
                                    () => _chkobbaMode = 'automatique',
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _bdChoice(
                                  label: 'Manuel',
                                  icon: Icons.touch_app,
                                  active: _chkobbaMode == 'manuel',
                                  onTap: () =>
                                      setState(() => _chkobbaMode = 'manuel'),
                                ),
                              ),
                            ],
                          ),
                          // Score cible.
                          if (scoreOptions.isNotEmpty) ...[
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                for (var i = 0;
                                    i < scoreOptions.length;
                                    i++) ...[
                                  if (i > 0) const SizedBox(width: 12),
                                  Expanded(
                                    child: _bdChoice(
                                      label: '${scoreOptions[i]} pts',
                                      icon: Icons.flag,
                                      active: _target == scoreOptions[i],
                                      onTap: () => setState(
                                        () => _target = scoreOptions[i],
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ],
                          const SizedBox(height: 24),
                          SizedBox(
                            width: double.infinity,
                            child: ComicButton(
                              label: 'JOUER',
                              icon: Icons.play_arrow,
                              variant: ComicButtonVariant.primary,
                              semanticLabel: Strings.menuLaunch,
                              onPressed: _launch,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Bouton BD à deux états : jaune quand il est actif, blanc sinon.
  Widget _bdChoice({
    required String label,
    required IconData icon,
    required bool active,
    required VoidCallback onTap,
  }) {
    return ComicButton(
      label: label,
      icon: icon,
      variant: active ? ComicButtonVariant.primary : ComicButtonVariant.white,
      semanticLabel: active ? '$label, sélectionné' : label,
      onPressed: onTap,
    );
  }

  /// Choix du mode de la Chkobba : automatique ou manuel.
  Widget _chkobbaModeRow() {
    Widget button(String mode, String label, String hint) {
      final active = _chkobbaMode == mode;
      return ElevatedButton(
        onPressed: () => setState(() => _chkobbaMode = mode),
        style: ElevatedButton.styleFrom(
          backgroundColor:
              active ? const Color(0xFFFACC15) : const Color(0x8C081735),
          foregroundColor: active ? Colors.black : Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 14),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(label, style: const TextStyle(fontWeight: FontWeight.w900)),
            const SizedBox(height: 4),
            Text(hint, style: const TextStyle(fontSize: 11)),
          ],
        ),
      );
    }

    return Row(
      children: [
        Expanded(
          child: button(
            'automatique',
            'Automatique',
            'Un clic, la meilleure prise',
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: button(
            'manuel',
            'Manuel',
            'Tu choisis tes cartes',
          ),
        ),
      ],
    );
  }

  /// Modes de la Chkobba (automatique / manuel) ou du Domino (aidé / défi).
  Widget _modeRow() {
    if (_selected.name == 'Chkobba') return _chkobbaModeRow();
    return _dominoModeRow();
  }

  /// Modes du Domino : aidé (indice, pioche bloquée) ou défi (sans aide).
  Widget _dominoModeRow() {
    Widget button(String mode, String label, String hint) {
      final active = _dominoMode == mode;
      return ElevatedButton(
        onPressed: () => setState(() => _dominoMode = mode),
        style: ElevatedButton.styleFrom(
          backgroundColor:
              active ? const Color(0xFFFACC15) : const Color(0x8C081735),
          foregroundColor: active ? Colors.black : Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 14),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(label, style: const TextStyle(fontWeight: FontWeight.w900)),
            const SizedBox(height: 4),
            Text(hint, style: const TextStyle(fontSize: 11)),
          ],
        ),
      );
    }

    return Row(
      children: [
        Expanded(
          child: button('aide', 'Aidé', 'Indice après 5 s, pioche bloquée'),
        ),
        const SizedBox(width: 16),
        Expanded(child: button('defi', 'Défi', 'Sans aide, pioche libre')),
      ],
    );
  }

  /// Sélecteur de niveau compact : un segmented control à 3 segments de largeur égale.
  Widget _difficultyRow({required bool wide}) {
    return Semantics(
      inMutuallyExclusiveGroup: true,
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: const Color(0x66081735),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0x26FFFFFF), width: 1.5),
        ),
        child: Row(
          children: [
            for (final o in difficultyOptions)
              Expanded(child: _difficultySegment(o)),
          ],
        ),
      ),
    );
  }

  Widget _difficultySegment(DifficultyOption o) {
    final active = _difficulty == o.difficulty;
    final fg = active ? o.activeForeground : const Color(0xB3FFFFFF);
    return Pressable(
      sound: Sfx.uiClick,
      semanticLabel: active ? '${o.label}, sélectionné' : o.label,
      onTap: () => setState(() => _difficulty = o.difficulty),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        constraints: const BoxConstraints(minHeight: 44),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        decoration: BoxDecoration(
          color: active ? o.activeBackground : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          boxShadow: active
              ? [BoxShadow(color: o.activeShadow, offset: const Offset(0, 2))]
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(o.icon, size: 16, color: fg),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                o.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'RobotoSlab',
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                  color: fg,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionLabel(String text) => Text(
        text.toUpperCase(),
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w900,
          letterSpacing: 2.2,
          color: Color(0xBFFFFFFF),
        ),
      );

  Widget _scoreRow(List<int> scores) {
    return Row(
      children: [
        for (var i = 0; i < scores.length; i++) ...[
          if (i > 0) const SizedBox(width: 12),
          Expanded(
            child: _choiceButton(
              label: '${scores[i]} points',
              active: _target == scores[i],
              onTap: () => setState(() => _target = scores[i]),
            ),
          ),
        ],
      ],
    );
  }

  Widget _playerRow() {
    return Row(
      children: [
        for (var count = 1; count <= 4; count++) ...[
          if (count > 1) const SizedBox(width: 12),
          Expanded(
            child: _choiceButton(
              label: '$count',
              active: _playerCount == count,
              onTap: () => setState(() => _playerCount = count),
            ),
          ),
        ],
      ],
    );
  }

  Widget _choiceButton({
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    return Pressable(
      sound: Sfx.uiClick,
      semanticLabel: label,
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active ? _gold : const Color(0x8C081735),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: active ? const Color(0xB3FFFFFF) : const Color(0x26FFFFFF),
            width: 2,
          ),
          boxShadow: active
              ? const [
                  BoxShadow(color: Color(0xFFD99921), offset: Offset(0, 3)),
                ]
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'RobotoSlab',
            fontSize: 18,
            fontWeight: FontWeight.w900,
            color: active ? const Color(0xFF513B00) : const Color(0xA6FFFFFF),
          ),
        ),
      ),
    );
  }
}

// =====================================================================
// Composants visuels
// =====================================================================

/// Fond sombre des cases BD du menu (encre semi-transparente).
Color get _comicInk => ComicPalette.ink.withAlpha(0xE6);
