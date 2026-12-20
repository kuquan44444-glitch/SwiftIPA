#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
command -v xcodebuild >/dev/null || { echo "Cần macOS có Xcode để build IPA."; exit 1; }
printf '==> SwiftIPA source: %s\n' "$(git rev-parse HEAD)"
xcodebuild -version
command -v xcodegen >/dev/null || HOMEBREW_NO_AUTO_UPDATE=1 HOMEBREW_NO_INSTALL_CLEANUP=1 brew install xcodegen
./Scripts/fetch-dependencies.sh
xcodegen generate
xcodebuild -resolvePackageDependencies -project SwiftIPA.xcodeproj -scheme SwiftIPA -derivedDataPath build/vi
xcodebuild build -project SwiftIPA.xcodeproj -scheme SwiftIPA -configuration Release \
  -sdk iphoneos -destination 'generic/platform=iOS' -derivedDataPath build/vi \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY="" DEVELOPMENT_TEAM=""
APP="build/vi/Build/Products/Release-iphoneos/SwiftIPA.app"
test -s "$APP/SwiftIPA"
test -d "$APP/vi.lproj"
test ! -e "$APP/embedded.mobileprovision"
test ! -e "$APP/_CodeSignature/CodeResources"
DST="build/vi-output"
mkdir -p "$DST"
STAGE="$(mktemp -d)"
trap 'rm -rf -- "$STAGE"' EXIT
mkdir "$STAGE/Payload"
ditto "$APP" "$STAGE/Payload/SwiftIPA.app"
OUT="$PWD/$DST/SwiftIPA-vi-unsigned.ipa"
test ! -e "$OUT"
(cd "$STAGE"; zip -qry "$OUT" Payload)
unzip -tq "$OUT"
(cd "$DST"; shasum -a 256 SwiftIPA-vi-unsigned.ipa > SwiftIPA-vi-unsigned.ipa.sha256)
