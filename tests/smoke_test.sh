#!/usr/bin/env bash
# smoke_test.sh — run flacast against test doubles (no phone, no audio needed).
# Usage: bash tests/smoke_test.sh
set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
STUB_BIN="$ROOT/tests/stub/bin"
PASS=0; FAIL=0
ok()   { PASS=$((PASS+1)); echo "  ok: $1"; }
fail() { FAIL=$((FAIL+1)); echo "  FAIL: $1"; }
summary() { echo; echo "smoke tests: $PASS passed, $FAIL failed"; [ "$FAIL" -eq 0 ]; }

# fresh isolated environment per test
new_env() {
  T=$(mktemp -d /tmp/flacast-test.XXXXXX)
  export STUB_DIR="$T/stub" TEST_MNT="$T/mnt"
  mkdir -p "$STUB_DIR" "$TEST_MNT/storage/emulated/0/Media/Music"
  export HOME="$T/home"; mkdir -p "$HOME"
  local i
  for i in $(seq 1 30); do : > "$TEST_MNT/storage/emulated/0/Media/Music/Song $i - Artist.flac"; done
  export PATH="$STUB_BIN:$PATH"
  unset STUB_NO_DEVICE FAKE_FZF_PICK
  OUT="$T/out.txt"
}

run_flacast() { ( cd "$ROOT" && bash ./flacast "$@" ) >"$OUT" 2>&1; echo $?; }

cleanup() { [ -n "${T:-}" ] && rm -rf "$T"; }
trap cleanup EXIT

echo "== 1. --refresh builds the cache (30 tracks) =="
new_env
rc=$(run_flacast --refresh)
cache="$HOME/.cache/flacast/library.list"
if [ "$rc" = 0 ] && [ "$(wc -l < "$cache")" = 30 ]; then ok "cache built with 30 entries"; else fail "refresh (rc=$rc)"; fi

echo "== 2. no reachable phone → clear error, exit 1 =="
new_env
export STUB_NO_DEVICE=1
rc=$(run_flacast --fzf)
if [ "$rc" = 1 ] && grep -qi "no reachable" "$OUT"; then ok "clear error, exit 1"; else fail "no-device handling (rc=$rc)"; fi

echo "== 3. picker: play selection, then ESC ends the session =="
new_env
export FAKE_FZF_PICK="Song 7"
rc=$(run_flacast --fzf)
pl="$STUB_DIR/last_playlist.m3u"
want="$TEST_MNT/storage/emulated/0/Media/Music/Song 7 - Artist.flac"
if [ "$rc" = 0 ] && [ "$(wc -l < "$pl")" = 1 ] && [ "$(cat "$pl")" = "$want" ]; then
  ok "picked track played with absolute path"
else fail "picker happy path (rc=$rc)"; fi
if [ "$(wc -l < "$STUB_DIR/mpv_args.log" 2>/dev/null || echo 0)" = 1 ]; then ok "mpv invoked exactly once"; else fail "mpv call count"; fi
if [ "$(cat "$STUB_DIR/mounts" 2>/dev/null || echo 0)" -ge 1 ]; then ok "phone was mounted"; else fail "no mount attempt"; fi

echo "== 4. --radio: selection + 20 random unique tracks, picks never repeated =="
new_env
export FAKE_FZF_PICK="Song 7"
rc=$(run_flacast --fzf --radio)
pl="$STUB_DIR/last_playlist.m3u"
total=$(wc -l < "$pl"); uniq_n=$(sort -u "$pl" | wc -l)
picks=$(grep -c "Song 7" "$pl")
if [ "$rc" = 0 ] && [ "$total" = 21 ] && [ "$uniq_n" = 21 ] && [ "$picks" = 1 ]; then
  ok "radio tail appended (21 unique tracks, pick appears once)"
else fail "radio mode (total=$total uniq=$uniq_n picks=$picks rc=$rc)"; fi

echo "== 5. ESC on first prompt → clean exit, nothing played =="
new_env
rc=$(run_flacast --fzf)
if [ "$rc" = 0 ] && [ ! -s "$STUB_DIR/mpv_args.log" ]; then ok "clean quit, no playback"; else fail "ESC abort (rc=$rc)"; fi

echo "== 6. --unmount calls unmount =="
new_env
rc=$(run_flacast --unmount)
if [ "$rc" = 0 ] && [ "$(cat "$STUB_DIR/unmounts" 2>/dev/null || echo 0)" = 1 ]; then ok "unmount called"; else fail "unmount (rc=$rc)"; fi

echo "== 7. no arguments → picker is the default =="
new_env
export FAKE_FZF_PICK="Song 3"
rc=$(run_flacast)
pl="$STUB_DIR/last_playlist.m3u"
if [ "$rc" = 0 ] && [ -s "$pl" ] && grep -q "Song 3 - Artist.flac" "$pl"; then
  ok "bare 'flacast' opens the picker"
else fail "default is picker (rc=$rc)"; fi

echo "== 8. --all plays the whole library directory =="
new_env
rc=$(run_flacast --all)
first=$(head -1 "$STUB_DIR/mpv_args.log" 2>/dev/null || true)
if [ "$rc" = 0 ] && [ "${first#* }" = "$TEST_MNT/storage/emulated/0/Media/Music" ]; then
  ok "whole-library mode takes the music dir"
else fail "--all mode (rc=$rc, args='$first')"; fi

echo "== 9. picked tracks retain special characters in a custom music directory =="
for folder in 'R&B' 'Music #1' 'Live\takes'; do
  cleanup
  new_env
  export FLACAST_PHONE_MUSIC_DIR="storage/emulated/0/$folder"
  want="$TEST_MNT/$FLACAST_PHONE_MUSIC_DIR/Example.flac"
  mkdir -p "${want%/*}"
  : > "$want"
  export FAKE_FZF_PICK="Example.flac"
  rc=$(run_flacast --fzf)
  pl="$STUB_DIR/last_playlist.m3u"
  if [ "$rc" = 0 ] && [ -s "$pl" ] && [ "$(cat "$pl")" = "$want" ]; then
    ok "picker preserves the directory $folder"
  else fail "incorrect playlist path for $folder (rc=$rc)"; fi
  unset FLACAST_PHONE_MUSIC_DIR
done

exit "$(summary >/dev/null; [ "$FAIL" -eq 0 ] && echo 0 || echo 1)"
