#!/usr/bin/env bash
# Lance les tests et relance UNE fois si le moteur flutter_tester plante
# (segmentation fault) ou reste bloqué (#2276, #2255).
# Un échec de test ordinaire n'est jamais relancé.
# Usage : run_tests_retry.sh <secondes par essai> <commande...>
set -uo pipefail

limit="$1"
shift
log="$(mktemp)"
trap 'rm -f "$log"' EXIT

for attempt in 1 2; do
  timeout -k 10 "$limit" "$@" 2>&1 | tee "$log"
  status="${PIPESTATUS[0]}"
  [ "$status" -eq 0 ] && exit 0
  if [ "$status" -ne 124 ] && [ "$status" -ne 137 ] &&
    ! grep -q "Shell subprocess crashed with segmentation fault" "$log"; then
    exit "$status"
  fi
  [ "$attempt" -eq 1 ] &&
    echo "::warning::flutter_tester planté ou bloqué (code $status) : relance"
done
exit "$status"
