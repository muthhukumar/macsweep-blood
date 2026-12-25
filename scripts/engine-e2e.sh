#!/bin/bash
# End-to-end check of the engine on throwaway files, with HOME pointed at a temporary folder.
# Moving to the Trash uses the real ~/.Trash for one uniquely named file, which is put back and removed.
set -u
# Works in build/ and not /private/tmp, which the duplicate finder skips.
cd "$(dirname "$0")/.."
BIN="$PWD/build/macsweep"; REAL_HOME="$HOME"
T=$(cd "$(mktemp -d "$PWD/build/e2e.XXXXXX")" && pwd -P); trap 'rm -rf "$T"' EXIT
fails=0
ok() { if eval "$2"; then echo "ok   $1"; else echo "FAIL $1"; fails=$((fails+1)); fi; }
H="$T/home"; D="$H/Library/Application Support/MacSweep Blood"
mkdir -p "$H/p/src" "$H/p/target" "$H/Library/Caches" "$H/.Trash" "$H/docs" "$T/outside"
echo '[package]' >"$H/p/Cargo.toml"
dd if=/dev/urandom of="$H/p/target/lib.rlib" bs=1m count=3 2>/dev/null
dd if=/dev/urandom of="$H/docs/a.bin" bs=1m count=2 2>/dev/null
cat "$H/docs/a.bin" >"$H/docs/b.bin"; cp -c "$H/docs/a.bin" "$H/docs/clone.bin"
ln "$H/docs/a.bin" "$H/docs/hard.bin"
printf x >>"$H/docs/b.bin"; dd if="$H/docs/a.bin" of="$H/docs/b.bin" bs=1m 2>/dev/null # exact copy again
mkfile 2m "$H/docs/zero.bin"
weird="$H/docs/tab	and
newline é.bin"; dd if=/dev/urandom of="$weird" bs=1m count=2 2>/dev/null
export HOME="$H"
before=$(( $(du -skx "$H" | cut -f1) * 1024 )) # the scan itself writes result files afterwards
"$BIN" scan "$H" >"$T/scan.txt"
ok "scan agrees with du" '[ "$(sed -n 2p "$D/tree.tsv" | cut -f4)" = "$before" ]'
"$BIN" twins >"$T/twins.txt"
ok "one duplicate group: a copy counts, a clone and a hard link don't" '[ "$(grep -c ^G "$D/twins.tsv")" = 1 ] && tail -1 "$T/twins.txt" | grep -q "2.0 MB"'

"$BIN" junk >"$T/junk.txt"
ok "build folder found through its marker" 'grep -q "p/target" "$D/junk.tsv"'
# Permanent delete must not follow links out of the Trash.
echo keep >"$T/outside/keep"; ln -s "$T/outside" "$H/.Trash/link"
mkdir "$H/.Trash/dir"; ln -s "$T/outside" "$H/.Trash/dir/link"; echo x >"$H/.Trash/dir/x"
printf '%s\n%s\n%s\n' "$H/.Trash/dir" "$H/.Trash/link" "$H/Library" >"$T/list"
"$BIN" sweep "$T/list" >/dev/null
ok "emptying the Trash deletes links, not what they point at" '[ -f "$T/outside/keep" ] && [ ! -e "$H/.Trash/dir" ] && [ ! -L "$H/.Trash/link" ]'
ok "the home Library is refused" '[ -d "$H/Library" ] && grep -q "Essential folder" "$D/sweep.tsv"'
# The window may quit while a sweep runs: a closed pipe must not stop it, and all of it is logged.
for i in 1 2 3 4 5 6; do echo x >"$H/.Trash/p$i"; done; ls -d "$H"/.Trash/p* >"$T/list"
"$BIN" sweep "$T/list" | head -c 1 >/dev/null; sleep 1
ok "a sweep outlives its window and logs every item" '[ -z "$(ls "$H/.Trash")" ] && [ "$(grep -c "/p[1-6]" "$D/log.tsv")" = 6 ]'
# Listing a folder that lives only in iCloud must not download it, or wait for it. Needs one on this Mac.
cloud=$(find "$REAL_HOME/Library/Mobile Documents" -maxdepth 6 -type d -flags +dataless -prune -print 2>/dev/null | head -1)
if [ -n "$cloud" ]; then
  perl -e 'alarm 10; exec @ARGV' "$BIN" scan "$(dirname "$cloud")" >/dev/null; code=$?
  ok "a folder that lives only in iCloud doesn't stall the scan and stays there" '[ $code = 0 ] && grep -q "^macsweep1" "$D/tree.tsv" && ls -ldO "$cloud" | grep -q dataless'
else echo "skip no iCloud-only folder on this Mac"; fi
# A real move to the real Trash and back.
export HOME="$REAL_HOME"
f="$T/macsweep-e2e-$$.txt"; echo hello >"$f"; printf '%s\n' "$f" >"$T/list"
DATA="$REAL_HOME/Library/Application Support/MacSweep Blood"; [ -f "$DATA/log.tsv" ] && cp "$DATA/log.tsv" "$T/log.bak"
"$BIN" sweep "$T/list" >/dev/null
went=$(cut -f5 "$DATA/sweep.tsv" | head -1)
ok "a file moves to the Trash" '[ ! -e "$f" ] && [ -f "$went" ]'
"$BIN" back "$went" "$f" >/dev/null
ok "and comes back unchanged" '[ "$(cat "$f")" = hello ] && [ ! -e "$went" ]'
# The window itself: choose a file, open the sheet, sweep, quit at once. Drawn offscreen, with the throwaway home.
rm -rf "$H/docs" "$H/p"; mkdir "$H/docs"; w="macsweep-e2e-window-$$.bin"; dd if=/dev/urandom of="$H/docs/$w" bs=1m count=12 2>/dev/null
HOME="$H" "$BIN" scan "$H" >/dev/null
HOME="$H" MACSWEEP_SHOT=1,1240,820,sweep "$BIN" --headless-render "$T/x.png" --frames 24 >/dev/null
ok "the window sweeps through the engine and waits for it before quitting" '[ ! -e "$H/docs/$w" ] && [ -f "$REAL_HOME/.Trash/$w" ] && grep -q "^T.*$w" "$D/log.tsv"'
rm -f "$REAL_HOME/.Trash/$w"
if [ -f "$T/log.bak" ]; then cp "$T/log.bak" "$DATA/log.tsv"; else rm -f "$DATA/log.tsv"; fi
rm -f "$DATA/sweep.tsv"
echo "$fails failed"; [ "$fails" = 0 ]
