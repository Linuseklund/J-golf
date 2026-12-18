#!/bin/sh
set -eu
cd "$(dirname "$0")"
plutil -lint Info.plist App/PrivacyInfo.xcprivacy JGolf.xcodeproj/project.pbxproj
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
xcrun swiftc App/Match.swift Tests/main.swift -o "$tmp/MatchTests"
"$tmp/MatchTests"
xcodebuild -project JGolf.xcodeproj -scheme JGolf -configuration Release -destination 'generic/platform=iOS' -derivedDataPath "$tmp/build" CODE_SIGNING_ALLOWED=NO build
app="$tmp/build/Build/Products/Release-iphoneos/JGolf.app"
test -f "$app/index.html"
test -f "$app/Assets.car"
test -f "$app/PrivacyInfo.xcprivacy"
xcrun lipo -verify_arch arm64 "$app/JGolf"
