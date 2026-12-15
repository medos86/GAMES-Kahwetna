#!/usr/bin/env bash
# Fixe la version minimale iOS du dossier généré par `flutter create` (issue #1574).
# firebase-core exige iOS 15.0 : avec la cible 13.0 générée par défaut, le build échoue.
# Usage : bash tool/set_ios_min_version.sh [version]   (défaut : 15.0)
set -euo pipefail

version="${1:-15.0}"

python3 - "$version" <<'PY'
import pathlib, re, sys

version = sys.argv[1]

podfile = pathlib.Path("ios/Podfile")
if podfile.exists():
    text = podfile.read_text(encoding="utf-8")
    line = f"platform :ios, '{version}'"
    pattern = re.compile(r"^\s*#?\s*platform :ios,.*$", re.M)
    if pattern.search(text):
        text = pattern.sub(line, text, count=1)
    else:
        text = line + "\n" + text
    podfile.write_text(text, encoding="utf-8")

pbxproj = pathlib.Path("ios/Runner.xcodeproj/project.pbxproj")
if pbxproj.exists():
    text = pbxproj.read_text(encoding="utf-8")
    text = re.sub(r"IPHONEOS_DEPLOYMENT_TARGET = [0-9.]+;",
                  f"IPHONEOS_DEPLOYMENT_TARGET = {version};", text)
    pbxproj.write_text(text, encoding="utf-8")

swift_package = pathlib.Path(
    "ios/Flutter/ephemeral/Packages/FlutterGeneratedPluginSwiftPackage/Package.swift"
)
if swift_package.exists():
    text = swift_package.read_text(encoding="utf-8")
    text = re.sub(r'\.iOS\("[0-9.]+"\)', f'.iOS("{version}")', text)
    swift_package.write_text(text, encoding="utf-8")

print(f"Version minimale iOS : {version}")
PY
