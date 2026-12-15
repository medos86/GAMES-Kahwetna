#!/usr/bin/env bash
# Test de tool/set_ios_min_version.sh (issue #1574) : exécute le vrai script dans un
# dossier temporaire avec un Podfile et un project.pbxproj au format flutter create.
set -euo pipefail

repo="$(cd "$(dirname "$0")/.." && pwd)"
script="$repo/tool/set_ios_min_version.sh"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

cd "$work"
mkdir -p ios/Runner.xcodeproj
mkdir -p ios/Flutter/ephemeral/Packages/FlutterGeneratedPluginSwiftPackage

# Cas 1 : Podfile avec la ligne commentée (format flutter create) et cible 13.0 / 12.0.
cat > ios/Podfile <<'POD'
# Uncomment this line to define a global platform for your project
# platform :ios, '12.0'

target 'Runner' do
end
POD
cat > ios/Runner.xcodeproj/project.pbxproj <<'PBX'
		97C147031CF9000F007C117D /* Debug */ = {
			buildSettings = {
				IPHONEOS_DEPLOYMENT_TARGET = 13.0;
			};
		};
		97C147041CF9000F007C117D /* Release */ = {
			buildSettings = {
				IPHONEOS_DEPLOYMENT_TARGET = 12.0;
			};
		};
PBX
cat > ios/Flutter/ephemeral/Packages/FlutterGeneratedPluginSwiftPackage/Package.swift <<'SWIFT'
let package = Package(
    platforms: [
        .iOS("13.0")
    ]
)
SWIFT

bash "$script" >/dev/null
grep -q "^platform :ios, '15.0'$" ios/Podfile \
  || { echo "FAIL: ligne platform absente du Podfile"; exit 1; }
grep -q "12.0\|13.0" ios/Podfile \
  && { echo "FAIL: ancienne version encore présente dans le Podfile"; exit 1; }
[ "$(grep -c "IPHONEOS_DEPLOYMENT_TARGET = 15.0;" ios/Runner.xcodeproj/project.pbxproj)" -eq 2 ] \
  || { echo "FAIL: IPHONEOS_DEPLOYMENT_TARGET non mis à jour"; exit 1; }
grep -q "13.0\|12.0" ios/Runner.xcodeproj/project.pbxproj \
  && { echo "FAIL: ancienne cible encore présente dans pbxproj"; exit 1; }
grep -q '.iOS("15.0")' ios/Flutter/ephemeral/Packages/FlutterGeneratedPluginSwiftPackage/Package.swift \
  || { echo "FAIL: package Swift non configuré pour iOS 15"; exit 1; }

# Cas 2 : idempotence, relancer ne change rien.
before="$(cat ios/Podfile ios/Runner.xcodeproj/project.pbxproj \
  ios/Flutter/ephemeral/Packages/FlutterGeneratedPluginSwiftPackage/Package.swift)"
bash "$script" >/dev/null
after="$(cat ios/Podfile ios/Runner.xcodeproj/project.pbxproj \
  ios/Flutter/ephemeral/Packages/FlutterGeneratedPluginSwiftPackage/Package.swift)"
[ "$before" = "$after" ] || { echo "FAIL: script non idempotent"; exit 1; }

# Cas 3 : Podfile sans ligne platform -> la ligne est ajoutée en tête.
printf "target 'Runner' do\nend\n" > ios/Podfile
bash "$script" >/dev/null
[ "$(head -n 1 ios/Podfile)" = "platform :ios, '15.0'" ] \
  || { echo "FAIL: ligne platform non ajoutée"; exit 1; }

# Cas 4 : sans dossier ios/ (ex. ios/ absent) -> le script ne plante pas.
rm -rf ios
bash "$script" >/dev/null || { echo "FAIL: crash sans dossier ios/"; exit 1; }

echo "OK : set_ios_min_version.sh passe"
