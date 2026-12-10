# Commandes de build

Lancer les commandes depuis la racine du dépôt.

## Préparer et vérifier le projet

```bash
flutter pub get
flutter analyze
flutter test
```

Lister les appareils Flutter disponibles :

```bash
flutter devices
```

Lancer l'application sur un appareil précis :

```bash
flutter run -d <id_appareil>
```

## iOS

Build iOS standard (appareil) :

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

Ce build n'est pas signé. Pour lancer l'application sur un iPhone depuis Xcode, ouvrir le workspace et configurer la signature dans **Signing & Capabilities** :

```bash
open ios/Runner.xcworkspace
```

Le produit Xcode se trouve dans `~/Library/Developer/Xcode/DerivedData/Runner-*/Build/Products/Debug-iphoneos/Runner.app`.

## Android

Build APK de debug :

```bash
flutter build apk --debug
```

Build Android App Bundle de release :

```bash
flutter build appbundle --release
```

Le build release doit utiliser la configuration de signature de publication avant d'être distribué.
