#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p build
stage=$(mktemp -d "${TMPDIR:-/tmp}/Skydive.XXXXXX")
trap 'rm -rf "$stage"' EXIT
app="$stage/Skydive Speak.app"
mkdir -p "$app/Contents/MacOS"
plutil -lint Info.plist
cp -X Info.plist "$app/Contents/"
xcrun swiftc -O Sources/Skydive.swift -o "$app/Contents/MacOS/SkydiveSpeak"
# Only clean metadata on this newly compiled local bundle.
xattr -cr "$app"
codesign --force --sign - "$app"
codesign --verify --strict --verbose "$app"
ditto --noextattr "$app" "build/Skydive Speak.app"
codesign --verify "build/Skydive Speak.app"
echo 'Ready. Run open "build/Skydive Speak.app"'
