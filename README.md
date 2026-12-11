# Kahwetne Flutter

Portage Flutter des jeux de cartes et de société kahwetne : **Chkobba, Domino, Belote (Coinche), Ludo et Rami**.
Le projet React d'origine n'est plus maintenu : la référence est désormais l'application Flutter elle-même.

## Sommaire

1. [Avancement des jeux](#avancement-des-jeux)
2. [Démarrage rapide](#démarrage-rapide)
3. [Compiler pour chaque plateforme](#compiler-pour-chaque-plateforme)
4. [Configuration](#configuration)
5. [Tests et CI](#tests-et-ci)
6. [Dépendances](#dépendances)
7. [Organisation du code](#organisation-du-code)
8. [Reste à faire et limites connues](#reste-à-faire-et-limites-connues)

## Avancement des jeux

| Jeu | Règles | IA | Écran | Tests |
|---|---|---|---|---|
| Domino | `lib/game/domino.dart` | `lib/game/domino_ai.dart`, pilotée par `domino_controller.dart` | `domino_screen.dart` | parité TS ↔ Dart (`test/parity/`) |
| Chkobba | `lib/game/chkobba.dart` | `chooseOpponentMove` (facile, moyen, difficile) | `chkobba_screen.dart`, règles dans `chkobba_rules_screen.dart` | `test/game/chkobba_test.dart`, `test/features/chkobba_*` |
| Belote (Coinche) | `lib/game/coinche.dart` | `chooseBid` et jeu de carte par niveau | `coinche_screen.dart` | `test/game/coinche_test.dart`, `test/features/coinche_controller_test.dart` |
| Ludo | `lib/game/ludo.dart` | `chooseMove` par niveau | `ludo_screen.dart`, `ludo_layout.dart` | `test/game/ludo_test.dart`, `test/features/ludo_*` |
| Rami | `lib/game/rami.dart` | `aiStep` par niveau | `rami_screen.dart` | `test/game/rami_test.dart`, `test/features/rami_controller_test.dart` |

## Démarrage rapide

Prérequis : Flutter installé et un projet créé avec `flutter create` contenant un `pubspec.yaml`.

```bash
cd ~/Documents/projects/kahwetne_flutter

flutter pub add shared_preferences flutter_svg flutter_soloud
flutter pub add --dev fake_async
# Copier lib/, test/ et assets/ dans le projet, puis adapter la section flutter: de pubspec.yaml
# (voir pubspec.yaml et PUBSPEC_FLUTTER_SECTION.yaml)

flutter pub get
flutter analyze
flutter test

flutter run                            # menu principal
flutter run --dart-define=PROBE=true   # écran de contrôle des tailles
flutter devices                        # lister les appareils disponibles
flutter run -d <id_appareil>           # lancer sur un appareil précis
```

## Compiler pour chaque plateforme

Le dépôt ne contient ni `android/`, ni `ios/`, ni `web/` : ils sont générés par `flutter create` sur votre machine.

```bash
flutter create . --platforms=android,ios,web --org com.kahwetne --project-name kahwetne
```

### Web

```bash
flutter run -d chrome        # lancer dans le navigateur
flutter build web            # build de production, dans build/web/
```

Points à vérifier :
- `shared_preferences` stocke le mode sans pub dans le navigateur (équivalent du `localStorage` de React).
- Les polices et l'image sont chargées comme assets, comme sur mobile.
- Le web est un build Flutter, pas le React : le rendu peut différer légèrement (texte, flou).
- Le format « téléphone » se teste dans Chrome avec les outils de développement (mode appareil), à 360 ou 393 px de large.

### Android

```bash
flutter build apk --debug                  # APK de debug
flutter build appbundle --release          # App Bundle de release
```

Le build release doit utiliser la configuration de signature de publication avant d'être distribué.

### iOS

```bash
flutter build ios --debug
```

Si la signature Flutter échoue avec `resource fork, Finder information, or similar detritus not allowed`, compiler sans signature avec Xcode :

```bash
xcodebuild \
  -workspace ios/Runner.xcworkspace \
  -scheme Runner \
  -destination 'generic/platform=iOS' \
  -configuration Debug \
  CODE_SIGNING_ALLOWED=NO \
  build
```

Ce build n'est pas signé. Pour lancer l'application sur un iPhone depuis Xcode, ouvrez le workspace et configurez la signature dans **Signing & Capabilities** :

```bash
open ios/Runner.xcworkspace
```

Le produit Xcode se trouve dans `~/Library/Developer/Xcode/DerivedData/Runner-*/Build/Products/Debug-iphoneos/Runner.app`.

## Configuration

### Orientation portrait et plein écran

`lib/main.dart` fixe déjà le portrait et le mode immersif (barre Android masquée) au démarrage.
Pour que le verrouillage soit aussi appliqué par le système dès l'ouverture :

**iOS** : dans `ios/Runner/Info.plist`, ne gardez que le portrait pour l'iPhone :
```xml
<key>UISupportedInterfaceOrientations</key>
<array>
    <string>UIInterfaceOrientationPortrait</string>
</array>
```

**Android** : dans `android/app/src/main/AndroidManifest.xml`, sur la balise `<activity>` principale :
```xml
android:screenOrientation="portrait"
```

### Style visuel (interrupteur)

- `lib/core/theme/game_style.dart` contient `kCartoonStyle`.
  - `true` : tapis bleu, bordure zellige, cadre terracotta, accents magenta et jaune.
  - `false` : style d'origine du jeu React (tapis vert, cadre brun, bannières jaune-orange et sky-indigo).
- Réglage actuel : `false`. Pour le style cartoon, remplacez `false` par `true`, puis relancez l'application.

### Sons

- Dépendance : `flutter_soloud`, choisie pour sa faible latence.
- Les sons sont déclenchés par `lib/core/audio/sounds.dart`, qui charge uniquement `assets/sounds/domino/<nom>.wav`.
- Fichiers attendus : `place.wav`, `draw.wav`, `pass.wav`, `win.wav`, `lose.wav` (voir `assets/sounds/domino/LISEZMOI.txt`).
- Le dossier `assets/sounds/domino/` doit être déclaré sous `assets:` dans `pubspec.yaml` (`patch_pubspec.py` peut le faire).
- Sans fichiers, le jeu reste silencieux. Les autres jeux n'ont pas encore de sons (issue #24).

### Écran d'ouverture et fonds

L'écran d'ouverture est **conservé** (décision de l'issue #34), bien que l'app React ouvre directement le menu.
Il donne au lancement une identité visuelle propre au portage et laisse le joueur démarrer d'un appui.
Pour le retirer, supprimez `splash_screen.dart` et pointez l'accueil vers le menu dans `lib/main.dart`.

- `lib/features/splash/splash_screen.dart` : fond aux iguanes, titre, « Touchez pour commencer ». Passage au menu après environ 2,4 s, ou dès l'appui.
- `assets/images/background.webp` (iguanes) : fond de l'ouverture.
- `assets/images/splash_background.webp` (désert vide) : fond du menu principal et du choix du niveau.
- Les voiles colorés par niveau (facile, moyen, difficile) restent appliqués sur le menu.

### Version de Flutter (CI)

Tous les workflows (`analyze.yml`, `apk.yml`, `goldens.yml`, `captures_emulateur.yml`) épinglent la même version de Flutter (`flutter-version:`), pour des builds reproductibles.

Pour la mettre à jour :

1. Choisir la nouvelle version stable sur https://docs.flutter.dev/release/whats-new (la version de Dart doit rester compatible avec `sdk:` dans `pubspec.yaml`).
2. Remplacer `flutter-version: '…'` dans les 4 workflows par la même valeur.
3. Lancer `analyze.yml` sur une branche et attendre le vert avant de fusionner sur `main`.
4. Mettre à jour cette section si la version change de majeure.

## Tests et CI

La CI (`.github/workflows/analyze.yml`) lance `flutter analyze` et `flutter test` à chaque push et pull request.

- `test/layout/` : règles de taille (formules CSS du source).
- `test/parity/domino_parity_test.dart` : test de non-régression. Rejoue 8 parties (245 actions) enregistrées à partir de l'ancien code `domino.ts`, et compare l'état complet et l'identité du retour à chaque action. Le hasard est rejoué depuis les tirages enregistrés.
- `test/parity/fixtures/domino_parity.json` : fixtures figées. Si une règle Domino change volontairement, mettez à jour ce JSON dans le même commit.
- `test/game/` : règles pures de chaque jeu.
- `test/features/` : contrôleurs et widgets.

## Dépendances

| Paquet | Rôle |
|---|---|
| `flutter_soloud` | effets sonores (`lib/core/audio/sounds.dart`) |
| `flutter_svg` | icônes des jeux (`assets/icons/*.svg`) |
| `shared_preferences` | mode sans pub (équivalent du `localStorage` de React) |
| `crypto` | SHA-256 de l'engagement et du mélange de la donne multijoueur (`lib/core/multiplayer/fair_deal.dart`) |
| `fake_async` (dev) | tests des contrôleurs avec minuteurs |

Paquets prévus par le guide de portage mais **non adoptés** :

- `go_router` : l'application garde le `Navigator` de Flutter avec une seule table de routes (`lib/app/game_routes.dart`, qui reprend le format des chemins de React Router).
- `flutter_animate` : les animations passent par `lib/widgets/` (`fade_slide_in.dart`, `pressable.dart`).
- `collection` : inutile. Le tri stable et le mélange sont dans `lib/core/utils/js_compat.dart`.
- `lucide_icons_flutter` : inutile. Les icônes sont des SVG locaux.

Si l'un de ces paquets est adopté plus tard, ajoutez-le à `pubspec.yaml` et mettez à jour cette liste dans le même commit.

## Organisation du code

- `lib/app/game_routes.dart` : table des routes des écrans de jeu.
- `lib/game/` : règles et IA de chaque jeu, en Dart pur. `common.dart` contient les joueurs et `other()`.
- `lib/features/<jeu>/` : écran, contrôleur et rendu des cartes ou pions.
- `lib/features/menu/` : le menu (liste des jeux, niveau et score, mode sans pub).
- `lib/features/splash/` : écran d'ouverture.
- `lib/widgets/` : effet d'appui et apparition progressive.
- `lib/core/layout/device_metrics.dart` : règles de taille.
- `assets/icons/*.svg` : les cinq icônes de jeu.

## Reste à faire et limites connues

**À fournir (non inclus dans le dépôt)**
- Polices Nunito et Bowlby One SC dans `assets/fonts/` (Google Fonts, licence OFL), aux noms indiqués dans `PUBSPEC_FLUTTER_SECTION.yaml`. Seule Roboto Slab est présente aujourd'hui.

**À faire**
- Ajouter des sons pour les autres jeux (issue #24).
- Le hasard utilise `RandomDouble` (un double dans [0, 1[), comme `Math.random` : c'est ce qui permet la parité.

**Limites d'approximation (menu, à valider sur captures)**
- Flou de fond approximé (sigma 12) ; sépia et rotation de teinte du fond non reproduits ; motif de points omis.
- Chiffres 7, 8 et 9 des icônes SVG : `flutter_svg` ne rend pas toujours le texte. À superposer en `Text` si besoin.
