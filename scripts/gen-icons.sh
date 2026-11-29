#!/usr/bin/env bash
# Regenerates the iOS and Android launcher icons from assets/icon/*.svg.
# Needs Google Chrome (renders the SVGs) and sips (macOS, resizes). Run from anywhere.
set -euo pipefail
cd "$(dirname "$0")/.."

CHROME="${CHROME:-/Applications/Google Chrome.app/Contents/MacOS/Google Chrome}"
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT

# render <svg> <out.png> <size> <opaque|transparent>
render() {
  local bg=FFFFFFFF; [ "$4" = transparent ] && bg=00000000
  printf '<html><body style="margin:0;background:transparent"><img src="file://%s" width="%s" height="%s" style="display:block"></body></html>' \
    "$PWD/$1" "$3" "$3" > "$tmp/r.html"
  "$CHROME" --headless=new --disable-gpu --hide-scrollbars --force-device-scale-factor=1 \
    --default-background-color=$bg --window-size="$3,$3" --screenshot="$2" "file://$tmp/r.html" >/dev/null 2>&1
}

# iOS: full-bleed, no alpha (iOS applies the corner mask)
ios=ios/Runner/Assets.xcassets/AppIcon.appiconset
render assets/icon/app_icon.svg "$tmp/ios.png" 1024 opaque
sips -s format png -s formatOptions best "$tmp/ios.png" --out "$ios/Icon-App-1024x1024@1x.png" >/dev/null
for f in "$ios"/Icon-App-*.png; do
  n="${f##*/}"; [ "$n" = "Icon-App-1024x1024@1x.png" ] && continue
  base="${n#Icon-App-}"; pt="${base%%x*}"; scale="${base##*@}"; scale="${scale%x.png}"
  px=$(awk "BEGIN{printf \"%d\", $pt*$scale + 0.5}")
  sips -z "$px" "$px" "$ios/Icon-App-1024x1024@1x.png" --out "$f" >/dev/null
done

# Android: legacy rounded icon + adaptive foreground (108dp canvas)
res=android/app/src/main/res
render assets/icon/app_icon_rounded.svg "$tmp/round.png" 512 transparent
render assets/icon/app_icon_foreground.svg "$tmp/fg.png" 432 transparent
for d in mdpi:48:108 hdpi:72:162 xhdpi:96:216 xxhdpi:144:324 xxxhdpi:192:432; do
  IFS=: read -r name px fg <<<"$d"
  sips -z "$px" "$px" "$tmp/round.png" --out "$res/mipmap-$name/ic_launcher.png" >/dev/null
  sips -z "$fg" "$fg" "$tmp/fg.png" --out "$res/mipmap-$name/ic_launcher_foreground.png" >/dev/null
done
echo "icons regenerated"
