#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
dest="${1:-build}"
mkdir -p "$dest"
tmp=$(mktemp -d "$dest/.kuropaw-XXXXXX")
trap 'rm -rf "$tmp"' EXIT
app="$tmp/KuroPaw.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources" "$tmp/KuroPaw.iconset"
cp Info.plist "$app/Contents/Info.plist"
cp Resources/*.wav "$app/Contents/Resources/"
xcrun swiftc -swift-version 6 -O -whole-module-optimization \
  Sources/{Pose,Ink,Silhouette,CatArt}.swift Tools/Icon.swift -o "$tmp/Icon"
"$tmp/Icon" "$tmp/KuroPaw.iconset"
iconutil -c icns "$tmp/KuroPaw.iconset" -o "$app/Contents/Resources/KuroPaw.icns"
xcrun swiftc -swift-version 6 -O -whole-module-optimization -target "$(uname -m)-apple-macosx14.0" \
  Sources/*.swift -o "$app/Contents/MacOS/KuroPaw"
if [[ ${KUROPAW_ANIMATED_ARROW:-0} == 1 ]]; then
  helper="$app/Contents/MacOS/KuroPawCursor"
  xcrun swiftc -swift-version 6 -O -target "$(uname -m)-apple-macosx14.0" Tools/CursorGuard.swift -o "$helper"
  codesign --force --sign - --timestamp=none "$helper"
fi
codesign --force --sign - --timestamp=none "$app"
codesign --verify --strict "$app"
if [[ -e "$dest/KuroPaw.app" ]]; then
  if [[ $(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$dest/KuroPaw.app/Contents/Info.plist") != io.github.twil3akine.KuroPaw ]]; then
    echo "同じ名前の別のアプリがあるので、出力先を変えてください。" >&2
    exit 1
  fi
  mv "$dest/KuroPaw.app" "$tmp/previous.app"
fi
mv "$app" "$dest/"
echo "$dest/KuroPaw.app"
