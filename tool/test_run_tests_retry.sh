#!/usr/bin/env bash
# Test de run_tests_retry.sh (#2276).
set -uo pipefail
script="$(cd "$(dirname "$0")" && pwd)/run_tests_retry.sh"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
fail=0

# Faux « flutter test » : compte ses appels, puis suit le scénario $1.
cat > "$tmp/fake.sh" <<'FAKE'
#!/usr/bin/env bash
echo x >> "$2"
n=$(wc -l < "$2")
crash="Shell subprocess crashed with segmentation fault."
case "$1" in
  ok) exit 0 ;;
  echec) echo "Some tests failed."; exit 1 ;;
  segfault_puis_ok) [ "$n" -eq 1 ] && { echo "$crash"; exit 1; }; exit 0 ;;
  bloque_puis_ok) [ "$n" -eq 1 ] && sleep 30; exit 0 ;;
  segfault_toujours) echo "$crash"; exit 1 ;;
esac
FAKE

check() { # scénario, code attendu, nombre d'appels attendu
  : > "$tmp/count"
  bash "$script" 2 bash "$tmp/fake.sh" "$1" "$tmp/count" > /dev/null 2>&1
  code=$?
  calls=$(wc -l < "$tmp/count" | tr -d ' ')
  if [ "$code" -ne "$2" ] || [ "$calls" -ne "$3" ]; then
    echo "ÉCHEC $1 : code $code (attendu $2), $calls appel(s) (attendu $3)"
    fail=1
  else
    echo "OK $1"
  fi
}

check ok 0 1
check echec 1 1
check segfault_puis_ok 0 2
check bloque_puis_ok 0 2
check segfault_toujours 1 2
exit "$fail"
