#!/bin/sh
# Typecheck with each error cut to its location, message, source line and hint.
cd "$(dirname "$0")/.." || exit 1
blood check 2>&1 | awk '/rejected|refused|^ok|^error/{print substr($0,1,330);n=6;next} /hint:/{print substr($0,1,260);next} /^ *[0-9]+ \|/&&n>0{print;n--}' | head -"${1:-60}"
