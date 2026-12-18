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
mode=${1:---archive}
case "$mode" in
  --upload) echo "J.GOLF · Signera och ladda upp en TestFlight-version till App Store Connect." ;;
  --archive) echo "J.GOLF · Skapa ett lokalt arkiv utan uppladdning." ;;
  *) echo "Välj --upload eller --archive"; exit 1 ;;
esac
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
if [[ "$mode" == --archive ]]; then
  echo "Välj Distribute App → TestFlight & App Store i Xcode."
  open -a Xcode "$archive"
  exit 0
fi
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cat >"$work/ExportOptions.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>method</key><string>app-store-connect</string>
  <key>teamID</key><string>$team</string>
  <key>signingStyle</key><string>automatic</string>
  <key>destination</key><string>upload</string>
  <key>manageAppVersionAndBuildNumber</key><true/>
  <key>uploadSymbols</key><true/>
</dict></plist>
PLIST
plutil -lint "$work/ExportOptions.plist"
echo "Laddar upp $bundle för team $team. Xcode kan justera byggnumret."
if ! xcodebuild -exportArchive -archivePath "$archive" -exportPath "$work/export" \
  -allowProvisioningUpdates -exportOptionsPlist "$work/ExportOptions.plist"; then
  echo "Uppladdningen kunde inte bekräftas. Kontrollera apposten och signeringen i Xcode."
  echo "Arkivet finns kvar i $archive"
  open -a Xcode "$archive"
  exit 1
fi
echo "Uppladdningskommandot slutfört. Kontrollera Apples bearbetning under TestFlight."
open https://appstoreconnect.apple.com/apps
