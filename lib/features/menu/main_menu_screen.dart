import '../../core/app/app_identity.dart';
import 'dart:async';
import 'dart:ui' show ImageFilter;
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/audio/sounds.dart';
import '../../core/multiplayer/publish_local_name.dart';
import '../../core/multiplayer/device_token_registration.dart';
import '../../core/multiplayer/firebase_anonymous.dart';
import '../../core/theme/comic_palette.dart';
import '../../core/theme/game_style.dart';
import '../../widgets/comic/comic_nav_pill.dart';
import '../../widgets/comic/comic_panel.dart';
import '../../widgets/exit_guard.dart';
import '../../widgets/comic/halftone_overlay.dart';
import '../../widgets/fade_slide_in.dart';
import 'profile_sheet.dart';
import '../../core/wallet/wallet_source.dart';
import '../friends/invite_banner.dart';
import '../friends/invite_feed.dart';
import '../../core/multiplayer/online_game.dart';
import '../friends/live_friends_screen.dart';
import '../../core/multiplayer/invite_service.dart';
import '../settings/settings_screen.dart';
import '../../core/services/first_launch_profile.dart';
import '../../core/services/profile_store.dart';
import '../../widgets/coin_balance_pill.dart';
import '../wallet/wallet_screen.dart';
import 'profile_setup_screen.dart';
import 'welcome_banner.dart';
import '../../widgets/pressable.dart';
import '../../widgets/texture_patterns.dart';
import '../../core/menu/menu_models.dart';
import '../../core/menu/save_summary.dart';
import '../../widgets/setup/game_hero.dart';
import '../../widgets/setup/resume_card.dart';
import '../../widgets/setup/section_divider.dart';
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
import '../domino/domino_controller.dart';
import '../domino/domino_screen.dart';
import '../../core/multiplayer/domino_move_sync.dart';
import 'online/online_room_panel.dart';
import '../stats/game_stats_entry.dart';
import '../../core/i18n/app_language.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../widgets/background_load_error.dart';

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
    this.wallet,
    this.initialGame,
  });

  /// Solde de pièces (#1893). Null en test : pas de pastille, aucun accès Firebase.
  final WalletSource? wallet;

  final void Function(LaunchRequest request)? onPlay;

  /// Jeu initial du carrousel. Utilisé notamment par les tests pour éviter les
  /// gestes de navigation du carrousel.
  final GameEntry? initialGame;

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

  /// Domino : « En ligne » sélectionné (salle par code, #2079) ou « Solo ».
  bool _dominoOnline = false;

  /// Chkobba / Domino Solo : une sauvegarde solo attend (boutons Reprendre dans le menu).
  bool _soloSaved = false;

  /// Résumé de la sauvegarde solo (carte « Partie en cours », #2206).
  SaveSummary _summary = const SaveSummary();
  Difficulty _savedDifficulty = Difficulty.facile;

  /// Réglages « Nouvelle partie » dépliés quand une sauvegarde attend.
  bool _newGameOpen = false;

  /// Mode du Domino choisi dans le menu : « aide » (indice, pioche bloquée) ou « defi ».
  String _dominoMode = 'aide';

  // Jeu affiché dans le carrousel : sa couleur teinte le fond du menu.
  GameEntry _focused = gameEntries.first;
  int _target = gameEntries.first.defaultTarget;
  int _playerCount = 1;
  int _seatCount = 4;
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
    final initialGame = widget.initialGame;
    if (initialGame != null) {
      _focused = initialGame;
      _selected = initialGame;
      _target = initialGame.defaultTarget;
    }
    _loadProfile();
    // L'échéance conservée est relue au démarrage (main) ; ici on suit seulement le service.
    _adFreeLeft = _secondsLeft();
    _adFree.active.addListener(_syncAdFree);
    _startCountdown();
    // Précharge la vidéo récompensée dès le menu (#1948) : sur iPhone elle n'était chargée qu'au tap.
    unawaited(RewardedVideoService.instance.preload());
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

  /// Permission push demandée au passage en mode En ligne, jamais au lancement (#2196).
  void _askPushOnOnline() {
    final firestore = FirebaseFirestore.instance;
    unawaited(() async {
      try {
        final uid = await firebaseAnonymousSignIn();
        if (uid == null) return;
        await registerPushOnOnlineAction(
          service: pushServiceFor(firestore),
          uid: uid,
          locale: appLanguage.value.name,
        );
      } catch (_) {
        // Firebase absent : le menu continue sans notification.
      }
    }());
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

  /// Ouvre le Portefeuille depuis le bloc profil (issue #1934) : solde, historique, gagner des pièces.
  void _openWallet() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => WalletScreen(wallet: widget.wallet),
      ),
    );
  }

  /// Ouvre la feuille Profil par-dessus l'accueil (#2184) : pas de changement d'écran.
  void _openProfile() {
    setState(() => _justCreated = false);
    showProfileSheet(context).then((_) => _refreshProfile());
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
      () => RewardedVideoService.instance.watch(
        purpose: RewardedVideoPurpose.adFree,
      ),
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
    final isChkobba = game.name == 'Chkobba';
    final isDomino = game.name == 'Domino';
    // Chkobba et Domino : pas de dialogue ici. Le choix Solo/En ligne vient d'abord ; la
    // reprise ne concerne que le Solo (boutons dans le menu, voir _buildDifficulty).
    var soloSaved = false;
    var summary = const SaveSummary();
    if (key != null && !isChkobba && !isDomino) {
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
    if ((isChkobba || isDomino) && key != null) {
      final saved = await const SharedPreferencesSavedGameStore().load(key);
      soloSaved = saved != null;
      if (saved != null) summary = SaveSummary.fromJson(saved);
      if (!mounted) return;
    }
    // Difficulté et score cible mémorisés par jeu (#113), proposés à la prochaine ouverture.
    final prefs = key == null ? null : await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _soloSaved = soloSaved;
      _summary = summary;
      _newGameOpen = false;
      if (isChkobba) {
        _chkobbaMode = prefs?.getString(_modePrefKey(key!)) ?? 'automatique';
      }
      _selected = game;
      _difficulty = difficultyFromPrefs(
        prefs?.getString(_difficultyPrefKey(key!)),
      );
      _target = targetFromPrefs(
        game,
        prefs?.getInt(_targetPrefKey(key!)),
      );
      _savedDifficulty = _difficulty;
      _screen = _MenuScreen.difficulty;
    });
  }

  static String _modePrefKey(String key) => 'kahwetne-mode-$key';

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

  /// Solo avec sauvegarde (Chkobba ou Domino) : « Reprendre » relance la partie sauvegardée
  /// avec la difficulté et le score cible qu'elle avait. Les réglages affichés dans le menu
  /// ne sont ni lus ni modifiés.
  Future<void> _resumeSolo() async {
    final key = savedGameKeys[_selected.route];
    if (key == null) return;
    markResumeConfirmed(key);
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    // Le mode de la partie sauvegardée, pas le réglage du bloc « Nouvelle partie ».
    if (_selected.name == 'Chkobba') {
      _chkobbaMode = prefs.getString(_modePrefKey(key)) ?? _chkobbaMode;
    }
    _launch(
      difficulty: difficultyFromPrefs(prefs.getString(_difficultyPrefKey(key))),
      target: targetFromPrefs(_selected, prefs.getInt(_targetPrefKey(key))),
      persist: false,
    );
  }

  /// « Nouvelle partie » : efface la sauvegarde solo, puis lance.
  Future<void> _newSolo() async {
    final key = savedGameKeys[_selected.route];
    if (key != null) {
      await const SharedPreferencesSavedGameStore().clear(key);
    }
    if (!mounted) return;
    setState(() => _soloSaved = false);
    _launch();
  }

  /// Lance le jeu sélectionné. [persist] : mémorise difficulté et score cible pour la
  /// prochaine ouverture ; une reprise ne réécrit pas ces réglages.
  void _launch({Difficulty? difficulty, int? target, bool persist = true}) {
    final key = savedGameKeys[_selected.route];
    final chosen = difficulty ?? _difficulty;
    final score = target ?? _target;
    if (key != null && persist) {
      unawaited(
        SharedPreferences.getInstance().then(
          (prefs) => prefs.setString(_difficultyPrefKey(key), chosen.name),
        ),
      );
      unawaited(
        SharedPreferences.getInstance().then(
          (prefs) => prefs.setInt(_targetPrefKey(key), score),
        ),
      );
    }
    final isDomino = _selected.name == 'Domino';
    final mode = _chkobbaMode;
    if (key != null && persist && _selected.name == 'Chkobba') {
      unawaited(
        SharedPreferences.getInstance().then(
          (prefs) => prefs.setString(_modePrefKey(key), mode),
        ),
      );
    }
    widget.onPlay?.call(
      LaunchRequest(
        game: _selected,
        difficulty: chosen,
        target: score,
        players: _playerCount,
        seats: _seatCount,
        mode: isDomino ? _dominoMode : _chkobbaMode,
      ),
    );
    // Au retour du jeu (bouton Menu), on revient à la liste des jeux (#365).
    setState(() {
      _screen = _MenuScreen.menu;
      _difficulty = Difficulty.facile;
    });
  }

  /// Domino en ligne : la partie est lancée en Défi, à 50 points (#2079).
  void _startOnlineDomino(DominoOnlineMatch match) {
    if (!mounted) return;
    unawaited(
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => DominoScreen(
            difficulty: Difficulty.moyen,
            targetScore: 50,
            mode: DominoMode.defi,
            online: match,
            wallet: widget.wallet,
          ),
        ),
      ),
    );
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
              if (_screen == _MenuScreen.difficulty)
                Positioned.fill(
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: levelBackgroundColors(_selected),
                        ),
                      ),
                      child: const HalftoneOverlay(child: SizedBox.expand()),
                    ),
                  ),
                )
              else
                _Background(difficulty: _difficulty),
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
                                    wallet: widget.wallet,
                                    onProfileTap: _openWallet,
                                    onIdentityTap: _openProfile,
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
                  // Le bandeau occupe toute la largeur : la pastille de solde n'est plus en haut à droite (#1934).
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

  Widget _buildDifficulty({required double vw, required bool sm}) {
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
              // En haut (pas centré) : les boutons Solo/En ligne gardent la même place.
              mainAxisAlignment: MainAxisAlignment.start,
              children: [
                SizedBox(height: sm ? 28 : 20),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 672),
                  child: Padding(
                    padding: EdgeInsets.all(sm ? 20 : 12),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Prototype (#2206) : à étendre ensuite aux autres jeux.
                        if (isChkobba) ...[
                          GameHero(
                            title: _selected.name,
                            mascotAsset: _selected.photoAsset,
                          ),
                          const SizedBox(height: 16),
                          _sectionLabel('Type de partie'),
                          const SizedBox(height: 8),
                          ChkobbaTableCards(
                            online: _chkobbaOnline,
                            onChanged: (online) {
                              setState(() => _chkobbaOnline = online);
                              if (online) _askPushOnOnline();
                            },
                          ),
                          const SizedBox(height: 16),
                        ],
                        if (isDomino) ...[
                          _sectionLabel('Type de partie'),
                          const SizedBox(height: 8),
                          ChkobbaTableCards(
                            online: _dominoOnline,
                            onChanged: (online) {
                              setState(() => _dominoOnline = online);
                              if (online) _askPushOnOnline();
                            },
                          ),
                          const SizedBox(height: 16),
                        ],
                        // Domino en ligne : même écran que Chkobba (amis, défis, invitations).
                        if (isDomino && _dominoOnline)
                          OnlineRoomPanel(
                            game: dominoGame,
                            friendsScreen: (onRoomCode) => buildLiveFriendsList(
                              onRoomCode,
                              game: dominoGame,
                            ),
                            onDominoStarted: _startOnlineDomino,
                          ),
                        // Panneau en ligne gardé monté (masqué hors « En ligne ») :
                        // bascule Solo/En ligne sans rechargement ni flash du panneau.
                        if (isChkobba)
                          Offstage(
                            offstage: !_chkobbaOnline,
                            child: OnlineRoomPanel(
                              openRoomCode: _openInviteCode,
                              onRoomOpened: _clearOpenInvite,
                              wallet: widget.wallet,
                            ),
                          ),
                        if (!((isChkobba && _chkobbaOnline) ||
                            (isDomino && _dominoOnline))) ...[
                          if (isChkobba && _soloSaved) ...[
                            ResumeCard(
                              summary: _summary,
                              levelLabel: difficultyOptions
                                  .firstWhere(
                                    (o) => o.difficulty == _savedDifficulty,
                                  )
                                  .label,
                              onResume: _resumeSolo,
                            ),
                            const SizedBox(height: 24),
                            SectionDivider(label: Strings.setupOr),
                            const SizedBox(height: 16),
                            SizedBox(
                              width: double.infinity,
                              child: ComicButton(
                                label: Strings.resumeNew,
                                icon: _newGameOpen
                                    ? Icons.expand_less
                                    : Icons.expand_more,
                                variant: ComicButtonVariant.white,
                                onPressed: () => setState(
                                  () => _newGameOpen = !_newGameOpen,
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                          ],
                          // Avec une sauvegarde Chkobba, les réglages sont repliés.
                          if (!isChkobba || !_soloSaved || _newGameOpen) ...[
                            _sectionLabel(Strings.menuDifficultyTitle),
                            const SizedBox(height: 8),
                            _difficultyRow(wide: wide),
                            if (isChkobba || isDomino) ...[
                              const SizedBox(height: 16),
                              _sectionLabel('Mode de jeu'),
                              const SizedBox(height: 8),
                              _modeRow(),
                            ],
                            // Pas de titre « Score » : « 100 points » se suffit à lui-même (#1869).
                            if (!_selected.isLudo &&
                                scoreOptions.isNotEmpty) ...[
                              const SizedBox(height: 16),
                              _scoreRow(scoreOptions),
                            ],
                            if (_selected.isLudo) ...[
                              const SizedBox(height: 16),
                              _sectionLabel(Strings.menuHumanPlayersCount),
                              const SizedBox(height: 8),
                              _playerRow(),
                              const SizedBox(height: 16),
                              _sectionLabel(Strings.menuTotalSeats),
                              const SizedBox(height: 8),
                              _seatRow(),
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
                            if (isChkobba && _soloSaved) ...[
                              Text(
                                Strings.resumeNewBody,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: ComicPalette.ink,
                                ),
                              ),
                              const SizedBox(height: 8),
                              _LaunchButton(
                                label: label,
                                sm: sm,
                                onTap: _newSolo,
                              ),
                            ] else if (isDomino && _soloSaved) ...[
                              ComicButton(
                                label: Strings.resumeContinue,
                                variant: ComicButtonVariant.primary,
                                onPressed: _resumeSolo,
                              ),
                              const SizedBox(height: 12),
                              ComicButton(
                                label: Strings.resumeNew,
                                variant: ComicButtonVariant.white,
                                onPressed: _newSolo,
                              ),
                            ] else
                              _LaunchButton(
                                  label: label, sm: sm, onTap: _launch),
                          ],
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

  /// Choix du mode de la Chkobba : automatique ou manuel.
  Widget _chkobbaModeRow() {
    return Row(
      children: [
        Expanded(
          child: _choiceButton(
            label: 'Automatique',
            active: _chkobbaMode == 'automatique',
            onTap: () => setState(() => _chkobbaMode = 'automatique'),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _choiceButton(
            label: 'Manuel',
            active: _chkobbaMode == 'manuel',
            onTap: () => setState(() => _chkobbaMode = 'manuel'),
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
    return Row(
      children: [
        Expanded(
          child: _choiceButton(
            label: 'Aidé',
            active: _dominoMode == 'aide',
            onTap: () => setState(() => _dominoMode = 'aide'),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _choiceButton(
            label: 'Défi',
            active: _dominoMode == 'defi',
            onTap: () => setState(() => _dominoMode = 'defi'),
          ),
        ),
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
          color: GameStyle.current.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: ComicPalette.ink, width: 3),
          boxShadow: const [
            BoxShadow(color: ComicPalette.ink, offset: Offset(0, 4)),
          ],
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
    final fg = active ? o.activeForeground : ComicPalette.ink;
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
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w900,
          letterSpacing: 2.2,
          color: _selected.name == 'Chkobba'
              ? ComicPalette.ink
              : const Color(0xBFFFFFFF),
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

  /// Places au total : 2, 3 ou 4 ; réduit le nombre d'humains si besoin.
  Widget _seatRow() {
    return Row(
      children: [
        for (var count = 2; count <= 4; count++) ...[
          if (count > 2) const SizedBox(width: 12),
          Expanded(
            child: _choiceButton(
              label: '$count',
              active: _seatCount == count,
              onTap: () => setState(() {
                _seatCount = count;
                if (_playerCount > count) _playerCount = count;
              }),
            ),
          ),
        ],
      ],
    );
  }

  Widget _playerRow() {
    return Row(
      children: [
        for (var count = 1; count <= _seatCount; count++) ...[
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

  /// Case BD : contour noir, ombre dure ; l'option choisie se remplit de jaune.
  Widget _choiceButton({
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    final blue = _selected.name == 'Chkobba';
    return Pressable(
      sound: Sfx.uiClick,
      semanticLabel: label,
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active
              ? (blue ? ComicPalette.tunisBlue : _gold)
              : GameStyle.current.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: ComicPalette.ink, width: 3),
          boxShadow: const [
            BoxShadow(color: ComicPalette.ink, offset: Offset(0, 4)),
          ],
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'Bangers',
            fontSize: 20,
            letterSpacing: 0.8,
            color: active
                ? (blue ? ComicPalette.white : ComicPalette.goldInk)
                : ComicPalette.ink,
          ),
        ),
      ),
    );
  }
}

// =====================================================================
// Composants visuels
// =====================================================================
