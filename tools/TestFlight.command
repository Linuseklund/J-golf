#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
if [[ "$(uname -s)" != Darwin ]] || ! xcrun --find xcodebuild >/dev/null 2>&1; then
  echo "Öppna projektet på en Mac med Xcode 26 eller senare."
  exit 1
fi
version=$(xcodebuild -version | awk 'NR==1 {print int($2)}')
if ((version < 26)); then
  echo "Välj Xcode 26 eller senare i Xcode → Settings → Locations."
  exit 1
fi
echo "J.GOLF · Skapa ett lokalt iPhone-arkiv. Ingen uppladdning görs."
echo "Ditt Apple-konto behöver vara tillagt i Xcode → Settings → Accounts."
read -r -p "Apple Team ID (10 tecken): " team
if [[ ! "$team" =~ ^[A-Z0-9]{10}$ ]]; then
  echo "Kontrollera Team ID på developer.apple.com/account."
  exit 1
fi
read -r -p "Bundle ID [se.linuseklund.jgolf]: " bundle
bundle=${bundle:-se.linuseklund.jgolf}
[[ "$bundle" =~ ^[a-zA-Z0-9-]+(\.[a-zA-Z0-9-]+)+$ ]] || { echo "Ogiltigt Bundle ID."; exit 1; }
read -r -p "Byggnummer [1]: " number
number=${number:-1}
[[ "$number" =~ ^[1-9][0-9]*$ ]] || { echo "Välj ett positivt heltal."; exit 1; }
sh ios/prepare.sh
archive="$HOME/Library/Developer/Xcode/Archives/$(date +%Y-%m-%d)/JGolf-$(date +%H%M%S)-$number.xcarchive"
mkdir -p "$(dirname "$archive")"
xcodebuild -project ios/JGolf.xcodeproj -scheme JGolf -configuration Release \
  -destination 'generic/platform=iOS' -archivePath "$archive" -allowProvisioningUpdates \
  DEVELOPMENT_TEAM="$team" PRODUCT_BUNDLE_IDENTIFIER="$bundle" CURRENT_PROJECT_VERSION="$number" \
  CODE_SIGN_STYLE=Automatic archive
app="$archive/Products/Applications/JGolf.app"
codesign --verify --strict "$app"
test -f "$app/index.html"
echo "Arkivet är skapat. Välj Distribute App → TestFlight & App Store i Xcode."
open -a Xcode "$archive"
