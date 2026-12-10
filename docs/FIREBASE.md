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
   ne sont **pas** commités (voir `.gitignore`).

## Secrets pour la CI (#1350)

Les workflows de build (`APK de test`, `Build iOS`) décodent les fichiers depuis des secrets
du dépôt. Sans secret, le build se fait sans Firebase, comme aujourd'hui.

```bash
base64 -w0 android/app/google-services.json | gh secret set GOOGLE_SERVICES_JSON_B64
base64 -w0 ios/Runner/GoogleService-Info.plist | gh secret set GOOGLE_SERVICE_INFO_PLIST_B64
```

Limite connue côté iOS : le fichier est bien présent dans `ios/Runner/`, mais pour qu'Xcode
l'embarque dans l'app, il doit aussi être ajouté à la cible *Runner* (Xcode, « Add Files »).
Le build Android ajoute le plugin Google Services automatiquement (`tool/apply_firebase_gradle.py`).

## Vérifier

- `flutter test test/core/services/firebase_bootstrap_test.dart` passe sans configuration.
- Sans `google-services.json`, l'app démarre et le menu hors ligne fonctionne.
