#!/usr/bin/env bash
# Tests de tool/check_version_tag.sh (#1513).
set -uo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
script="$here/check_version_tag.sh"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
printf 'name: app\nversion: 1.2.3+7\n' > "$tmp/pubspec.yaml"
fail=0
expect() { # $1 = attendu (0 ou 1), $2.. = commande
  local want="$1"; shift
  "$@" >/dev/null 2>&1; local got=$?
  if [[ "$got" -ne "$want" ]]; then echo "ÉCHEC : $*  (attendu $want, obtenu $got)"; fail=1; fi
}
expect 0 bash "$script" v1.2.3 "$tmp/pubspec.yaml"
expect 1 bash "$script" v1.2.4 "$tmp/pubspec.yaml"
expect 1 bash "$script" 1.2.3 "$tmp/pubspec.yaml"
expect 1 bash "$script" v1.2 "$tmp/pubspec.yaml"
expect 1 bash "$script" "" "$tmp/pubspec.yaml"
expect 1 bash "$script" v1.2.3 "$tmp/absent.yaml"
[[ $fail -eq 0 ]] && echo "Tests check_version_tag : OK"
exit $fail
