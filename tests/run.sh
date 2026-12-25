#!/usr/bin/env bash
# Runs every Ledger test outside the game: syntax, globals, the game
# functions Ledger uses, and the test files in this folder.
#   bash tests/run.sh [path to wow-apis-list]
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
fail=0

echo "== Syntax"
while IFS= read -r f; do luac5.1 -p "$root/$f" || fail=1; done < <(cd "$root" && git ls-files '*.lua' | grep -vE '^(Libs|tests|tools)/')

echo "== Globals Ledger sets (only SLASH_, BINDING_ and LedgerOfAzerothDB are allowed)"
bad=$(cd "$root" && for f in $(git ls-files '*.lua' | grep -vE '^(Libs|tests|tools)/'); do luac5.1 -o /dev/null -l "$f" | grep SETGLOBAL | grep -vE 'SLASH_|BINDING_|LedgerOfAzerothDB' | sed "s|^|$f: |"; done)
if [ -n "$bad" ]; then echo "$bad"; fail=1; else echo "none"; fi

echo "== Names that are not defined anywhere (typos)"
if command -v luacheck >/dev/null; then (cd "$root" && luacheck . --no-color -q) || fail=1; else echo "luacheck not installed, skipped"; fi

echo "== Game calls outside the game layer (Core/Game.lua)"
lua5.1 "$root/tests/compat_check.lua" "$root" || fail=1

echo "== Functions Forever does not have (tests/forever_missing.lua)"
lua5.1 "$root/tests/missing_check.lua" "$root" || fail=1

echo "== Combat log (never allowed)"
if grep -rnE "(On|RegisterEvent|RegisterUnitEvent)\(\s*[\"']COMBAT_LOG" --include=*.lua "$root/Core" "$root/Modules" "$root/UI"; then fail=1; else echo "not used"; fi

if [ -n "${1:-}" ] && [ -f "$1/data/forever.json" ]; then
  echo "== Game functions"
  # Shows game functions missing in Forever. Ledger checks before it calls
  # them, so this is for reading, not a failure.
  python3 "$root/tools/api/check_api.py" "$root" "$1/data/forever.json"
  git -C "$root" diff --quiet -- Core/ApiUsed.lua || echo "NOTE Core/ApiUsed.lua is out of date: commit the new one"
fi

echo "== Tests"
cd "$root/tests"
for t in smoke*.lua t_*.lua; do
  # Each test runs as the Forever client does: without the functions it lacks.
  out=$(LUA_INIT="@$root/tests/forever_missing.lua" lua5.1 "$t" "$root" 2>&1)
  code=$?
  last=$(printf "%s" "$out" | tail -1)
  if [ $code -ne 0 ] || ! printf "%s" "$last" | grep -q "OK"; then
    echo "FAIL $t"; printf "%s\n" "$out" | tail -25; fail=1
  else
    echo "ok   $t ($last)"
  fi
done
exit $fail
