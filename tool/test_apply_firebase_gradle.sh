#!/usr/bin/env bash
# Test du patch Gradle Firebase (issue #1350) : sans fichier, rien ne change ; avec, le plugin est ajouté une seule fois.
set -euo pipefail

here="$(cd "$(dirname "$0")" && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

mkdir -p "$tmp/app"
cat > "$tmp/settings.gradle.kts" <<'GRADLE'
plugins {
    id("dev.flutter.flutter-plugin-loader") version "1.0.0"
}
GRADLE
cat > "$tmp/app/build.gradle.kts" <<'GRADLE'
plugins {
    id("com.android.application")
}
GRADLE

# Sans google-services.json : aucune modification.
python3 "$here/apply_firebase_gradle.py" "$tmp"
if grep -q "google-services" "$tmp/settings.gradle.kts"; then
  echo "échec : modifié sans google-services.json"
  exit 1
fi

# Avec le fichier : plugin ajouté, puis relancé sans doublon.
touch "$tmp/app/google-services.json"
python3 "$here/apply_firebase_gradle.py" "$tmp"
python3 "$here/apply_firebase_gradle.py" "$tmp"

count="$(grep -c "com.google.gms.google-services" "$tmp/settings.gradle.kts")"
if [ "$count" != "1" ]; then
  echo "échec : plugin présent $count fois dans settings"
  exit 1
fi
if ! grep -q 'id("com.google.gms.google-services")' "$tmp/app/build.gradle.kts"; then
  echo "échec : plugin absent de app/build.gradle.kts"
  exit 1
fi
echo "ok : patch Gradle Firebase"
