#!/usr/bin/env bash
# Vérifie qu'un tag de release (vX.Y.Z) correspond à la version du pubspec.yaml (#1513).
# Usage : bash tool/check_version_tag.sh <tag> [chemin/pubspec.yaml]
set -euo pipefail

tag="${1:-}"
pubspec="${2:-pubspec.yaml}"

if [[ ! "$tag" =~ ^v([0-9]+\.[0-9]+\.[0-9]+)$ ]]; then
  echo "Tag invalide : '$tag' (attendu vX.Y.Z)" >&2
  exit 1
fi
tag_version="${BASH_REMATCH[1]}"

pub_line="$(grep -E '^version:' "$pubspec" | head -n1 || true)"
if [[ -z "$pub_line" ]]; then
  echo "Pas de ligne 'version:' dans $pubspec" >&2
  exit 1
fi
pub_version="${pub_line#version:}"
pub_version="${pub_version//[[:space:]]/}"
pub_version="${pub_version%%+*}"

if [[ "$tag_version" != "$pub_version" ]]; then
  echo "Désaccord : tag v$tag_version, pubspec $pub_version" >&2
  exit 1
fi
echo "OK : tag v$tag_version = pubspec $pub_version"
