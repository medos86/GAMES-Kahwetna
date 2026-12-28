import 'dart:async';

import 'package:firebase_database/firebase_database.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'app/game_routes.dart';
import 'core/app/fresh_start.dart';
import 'core/wallet/wallet_source.dart';
import 'core/app/app_identity.dart';
import 'core/audio/sounds.dart';
import 'core/layout/device_metrics.dart';
import 'core/services/ad_free_service.dart';
import 'core/services/ads_service.dart';
import 'core/services/card_animations.dart';
import 'core/multiplayer/device_token_registration.dart';
import 'core/multiplayer/firebase_anonymous.dart';
import 'core/multiplayer/global_presence_boot.dart';
import 'core/multiplayer/in_game_status.dart';
import 'core/multiplayer/presence_rtdb.dart';
import 'core/services/firebase_bootstrap.dart';
import 'core/services/profile_store.dart';
import 'core/services/reaction_stickers.dart';
import 'core/services/terms_service.dart';
import 'core/services/toast.dart';
import 'core/i18n/app_language.dart';
import 'core/i18n/app_localizations.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/comic_theme.dart';
import 'core/theme/game_style.dart';
import 'features/comic_demo/comic_demo_screen.dart';
import 'core/services/feedback_settings.dart';
import 'features/menu/main_menu_screen.dart';
import 'features/friends/friend_request_feed.dart';
import 'features/friends/invite_feed.dart';
import 'core/menu/menu_models.dart';
import 'features/splash/splash_screen.dart';
import 'features/terms/terms_screen.dart';
import 'features/update/update_gate.dart';

/// Lancer avec `flutter run --dart-define=PROBE=true` pour afficher l'écran de contrôle des tailles.
const bool kSizeProbe = bool.fromEnvironment('PROBE');

/// Lancer avec `flutter run --dart-define=COMIC_DEMO=true` pour afficher la page de démo BD (issue #98).
const bool kComicDemo = bool.fromEnvironment('COMIC_DEMO');

final _navigatorKey = GlobalKey<NavigatorState>();
final _messengerKey = GlobalKey<ScaffoldMessengerState>();

/// Plein écran immersif (barre de navigation Android et barre d'état masquées,
/// elles reviennent au glissement depuis le bord) et portrait uniquement.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations(const [
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  // Sons chargés dès l'ouverture de l'application, pour qu'ils soient prêts au premier coup.
  unawaited(Sounds.preload());
  // Langue sauvegardée relue avant le premier écran (#116).
  await loadLanguage();
  // Réglage des animations de cartes relu avant le premier écran (#224).
  await loadCardAnimations();
  // Réglage des réactions BD relu avant le premier écran (#762).
  await loadReactionStickers();
  // Réglages Sons et Vibrations relus avant le premier écran (#2244).
  await loadFeedbackSettings();
  // Échéance du mode sans pub relue avant le premier écran : pas de bannière qui clignote au démarrage.
  await AdFreeService.instance.load();
  // Ancien pseudo en ligne repris par le profil, une seule fois (#1634).
  await migrateLegacyOnlinePseudo();
  // Firebase (mode en ligne) : absent ou mal configuré, le jeu hors ligne continue (#1340).
  final firebaseReady = await initFirebaseIfConfigured();
  // Charte à cocher (#2229) : ni compte en ligne, ni notifications, ni pubs avant l'accord.
  await TermsService.instance.load();
  _firebaseReady = firebaseReady;
  if (TermsService.instance.accepted) _startServices();
  onFreshStart = _freshStart;
  runApp(const KahwetneApp());
}

bool _firebaseReady = false;

/// Services qui traitent des données : lancés seulement après acceptation (#2229).
void _startServices() {
  // Présence globale (#1974) : publiée en arrière-plan, jamais bloquante.
  if (_firebaseReady) {
    _presence = startGlobalPresence(
      signIn: firebaseAnonymousSignIn,
      store: RtdbPresenceStore(db: FirebaseDatabase.instance),
    );
    // « En partie » (#2137) : publié pour le même compte que la présence.
    unawaited(
      _presence!.then((presence) async {
        if (presence == null) return;
        await InGameStatus.instance.attach(presence.store, presence.uid);
      }),
    );
    // Jeton push enregistré au lancement si la permission est déjà accordée (#2193) :
    // le destinataire d'une invitation est notifié même sans ouvrir l'écran Amis.
    unawaited(registerPushAtLaunch(signIn: firebaseAnonymousSignIn));
  }
  // Consentement (UMP puis ATT) et SDK publicitaire lancés seulement après une frame :
  // iOS n'affiche ni le formulaire UMP ni l'alerte ATT tant que l'interface n'est pas visible.
  // Une erreur d'init ne doit jamais empêcher de jouer.
  WidgetsBinding.instance.addPostFrameCallback((_) {
    unawaited(AdsService.instance.initialize().catchError((Object _) {}));
  });
}

Future<GlobalPresence?>? _presence;

/// Après suppression du compte : coupe les liens avec l'ancien compte puis
/// rouvre le menu, qui affiche aussitôt l'écran du pseudo.
void _freshStart() {
  unawaited(_presence?.then((presence) => presence?.detach()));
  unawaited(InGameStatus.instance.detach());
  resetLiveInviteFeed();
  resetLiveIncomingRequests();
  resetLiveWalletSource();
  _startServices();
  final navigator = _navigatorKey.currentState;
  if (navigator == null) return;
  replaceAllRoutes(navigator, (_) => UpdateGate(child: _menuScreen()));
}

/// Menu principal branché sur les flux en ligne.
Widget _menuScreen() {
  return MainMenuScreen(
    onPlay: _onPlay,
    invites: liveInviteFeed(),
    wallet: liveWalletSource(),
    incomingRequests: liveIncomingRequests(),
  );
}

/// Le menu envoie la partie choisie vers sa route ; un jeu sans écran n'est jamais ignoré en silence.
void _onPlay(LaunchRequest request) {
  if (gameForRoute(request.game.route) == null) {
    final messenger = _messengerKey.currentState;
    if (messenger != null) showToastOn(messenger, 'Bientôt disponible');
    return;
  }
  _navigatorKey.currentState?.pushNamed(request.location);
}

/// Premier écran : vérification de mise à jour, puis splash, charte, menu (issue #1856).
Widget _firstScreen() {
  return UpdateGate(
    child: SplashScreen(
      next: TermsGate(
        onAccepted: _startServices,
        // Builder : les flux en ligne ne sont créés qu'après l'accord.
        next: Builder(builder: (_) => _menuScreen()),
      ),
    ),
  );
}

class KahwetneApp extends StatelessWidget {
  const KahwetneApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppLanguage>(
      valueListenable: appLanguage,
      builder: (context, language, _) => MaterialApp(
        locale: localeOf(language),
        // Sans ces délégués, tout TextField plante (écran « Jouer en ligne », issue #1436).
        localizationsDelegates: kAppLocalizationsDelegates,
        // Mise en page toujours en LTR, même en arabe : les boutons gardent leur place (#241).
        // Les textes arabes gardent leur sens propre (bidi du moteur de texte).
        builder: (context, child) => Directionality(
          textDirection: TextDirection.ltr,
          child: child!,
        ),
        navigatorKey: _navigatorKey,
        scaffoldMessengerKey: _messengerKey,
        onGenerateRoute: (settings) => buildGameRoute(settings.name),
        debugShowCheckedModeBanner: false,
        title: kAppName,
        theme: kComicStyle
            ? buildComicTheme()
            : ThemeData(
                brightness: Brightness.dark,
                scaffoldBackgroundColor: AppColors.background,
                colorScheme: const ColorScheme.dark(
                  primary: AppColors.primary,
                  secondary: AppColors.secondary,
                  error: AppColors.destructive,
                ),
              ),
        home: kComicDemo
            ? const ComicDemoScreen()
            : kSizeProbe
                ? const SizeProbeScreen()
                : _firstScreen(),
      ),
    );
  }
}

/// Écran de contrôle : affiche la taille de l'appareil et les valeurs calculées.
class SizeProbeScreen extends StatelessWidget {
  const SizeProbeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final m = DeviceMetrics(width: size.width, height: size.height);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Text(
            '${m.width.toStringAsFixed(0)} × ${m.height.toStringAsFixed(0)}\n'
            'compact : ${m.isCompact}\n'
            'game-unit : ${m.gameUnit.toStringAsFixed(1)}\n'
            'carte Rami : ${m.ramiHandCardWidth.toStringAsFixed(1)}\n'
            'carte Belote : ${m.coincheCardWidth.toStringAsFixed(1)}',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.foreground,
              fontSize: 18,
              height: 1.5,
            ),
          ),
        ),
      ),
    );
  }
}
