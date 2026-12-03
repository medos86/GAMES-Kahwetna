# Firebase (mode en ligne)

Le mode en ligne utilise Firebase sur le plan Spark (Firestore + authentification anonyme).
Sans configuration, l'application démarre quand même et le mode en ligne est désactivé.

## Procédure (une fois, sur ton poste)

1. Créer un projet Firebase (plan Spark) dans la console Firebase.
2. Activer **Firestore** (mode production) et **Authentication → Anonyme**.
3. Installer la CLI : `dart pub global activate flutterfire_cli`.
4. Lancer `flutterfire configure` à la racine du dépôt et choisir le projet.
   Cela génère `lib/firebase_options.dart` (identifiants publics de l'app).
5. Les fichiers natifs `android/app/google-services.json` et `ios/Runner/GoogleService-Info.plist`
   ne sont **pas** commités (voir `.gitignore`). Pour la CI, les ajouter comme secrets du dépôt
   (base64) et les restaurer dans le workflow avant le build.

## Vérifier

- `flutter test test/core/services/firebase_bootstrap_test.dart` passe sans configuration.
- Sans `google-services.json`, l'app démarre et le menu hors ligne fonctionne.
