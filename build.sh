#!/bin/bash
# ./build.sh            build "build/MacSweep Blood.app"
# ./build.sh install    also put it in /Applications and open it
set -euo pipefail
cd "$(dirname "$0")"
ID=com.muthu.macsweep.blood; EXE=MacSweepBlood; APP="build/MacSweep Blood.app"
mkdir -p build
blood build macsweep.main --release -o build/macsweep
rm -rf "$APP"; mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp build/macsweep "$APP/Contents/MacOS/$EXE"
cp assets/Info.plist "$APP/Contents/"; cp assets/AppIcon.icns "$APP/Contents/Resources/"; cp -R assets/fonts "$APP/Contents/Resources/"
if security find-identity -p codesigning | grep -q '"Local Code Signing"'; then SIGN="Local Code Signing"
else SIGN="-"; echo "warning: no \"Local Code Signing\" certificate; Full Disk Access will reset on every build"; fi
codesign --force --sign "$SIGN" --identifier "$ID" "$APP"
echo "built $APP ($(du -sh "$APP" | cut -f1))"
if [ "${1:-}" = install ]; then
  if pgrep -x "$EXE" >/dev/null; then echo "MacSweep Blood is open. Quit it and run this again."; exit 1; fi
  rm -rf "/Applications/MacSweep Blood.app"; cp -R "$APP" /Applications/; open "/Applications/MacSweep Blood.app"
fi
