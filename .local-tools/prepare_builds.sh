#!/usr/bin/env bash
set -euo pipefail

repo="$(cd "$(dirname "$0")/.." && pwd)"
cd "$repo"

if [[ "$(uname -s)" != "Darwin" ]]; then
  echo "Ce script doit être exécuté sur macOS pour préparer Android et iOS." >&2
  exit 1
fi

if ! command -v flutter >/dev/null 2>&1; then
  echo "Commande requise introuvable : flutter" >&2
  exit 1
fi

echo "Nettoyage Flutter..."
flutter clean

clean_generated_dir() {
  local relative_path="$1"
  case "$relative_path" in
    android/.gradle|ios/Pods|ios/.symlinks|ios/Flutter/ephemeral) ;;
    *)
      echo "Chemin de nettoyage inattendu : $relative_path" >&2
      return 1
      ;;
  esac

  if [[ -e "$repo/$relative_path" ]]; then
    rm -rf -- "$repo/$relative_path"
  fi
}

clean_generated_dir android/.gradle
clean_generated_dir ios/Pods
clean_generated_dir ios/.symlinks
clean_generated_dir ios/Flutter/ephemeral

platforms=()
if [[ ! -f android/app/src/main/AndroidManifest.xml ]]; then
  platforms+=(android)
fi
if [[ ! -f ios/Runner.xcodeproj/project.pbxproj || ! -f ios/Podfile ]]; then
  platforms+=(ios)
fi

if ((${#platforms[@]} > 0)); then
  platform_list="$(IFS=,; echo "${platforms[*]}")"
  echo "Génération des fichiers natifs manquants : $platform_list"
  flutter create . \
    --platforms="$platform_list" \
    --org com.kahwetne \
    --project-name kahwetne \
    --no-pub
fi

echo "Configuration des identifiants publicitaires natifs..."
bash tool/patch_ad_app_ids.sh android
bash tool/patch_ad_app_ids.sh ios

echo "Récupération des dépendances Flutter..."
flutter pub get

bash tool/set_ios_min_version.sh 15.0

if [[ ! -f ios/Podfile ]]; then
  echo "Podfile iOS introuvable après la génération du projet." >&2
  exit 1
fi
if ! command -v pod >/dev/null 2>&1; then
  echo "CocoaPods est requis, mais la commande 'pod' est introuvable." >&2
  exit 1
fi

echo "Installation des dépendances iOS..."
(cd ios && pod install)

echo "Build Android release..."
flutter build apk --release

echo "Build iOS release sans signature..."
flutter build ios --release --no-codesign

echo "Builds terminés."
echo "APK : build/app/outputs/flutter-apk/app-release.apk"
echo "iOS : build/ios/iphoneos/Runner.app (non signé)"
