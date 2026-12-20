#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
VENDOR="$ROOT/Vendor"
ZSIGN_DIR="$VENDOR/zsign"
ZSIGN_REPO="https://github.com/zhlynn/zsign.git"
# Pinned so a change on zsign's master can't break the build or signing unnoticed.
# To update: set a newer commit here, build, sign a few apps, then commit.
ZSIGN_REF="${ZSIGN_REF:-9299685bab7ef99827e06e5dfda93af747386590}"
OPENSSL_INCLUDE_DIR="$VENDOR/openssl-include/openssl"
# Use the exact SwiftPM commit in Package.resolved, not the GitHub Releases API.
OPENSSL_REPO="https://github.com/krzyzanowskim/OpenSSL.git"
OPENSSL_REF="0a6149bff4fb00921ce0ec1811f726b166638095"
OPENSSL_HEADERS="Frameworks/OpenSSL.xcframework/ios-arm64/OpenSSL.framework/Headers"

mkdir -p "$VENDOR"

if [ ! -d "$ZSIGN_DIR/.git" ]; then
  echo "==> Cloning zsign"
  rm -rf "$ZSIGN_DIR"
  git init -q "$ZSIGN_DIR"
  git -C "$ZSIGN_DIR" remote add origin "$ZSIGN_REPO"
fi
echo "==> Checking out zsign $ZSIGN_REF"
git -C "$ZSIGN_DIR" fetch -q --depth 1 origin "$ZSIGN_REF"
git -C "$ZSIGN_DIR" checkout -q FETCH_HEAD

# The SwiftPM/xtool build (Package.swift) expects zsign's sources here.
ln -sfn ../Vendor/zsign/src "$ROOT/ZSignKit/zsign"

echo "==> Checking the sources SwiftIPA expects"
for file in src/bundle.cpp src/bundle.h src/openssl.cpp src/openssl.h src/macho.cpp src/macho.h src/archo.cpp src/archo.h src/signing.cpp src/signing.h src/common/common.h src/common/mach-o.h; do
  if [ ! -f "$ZSIGN_DIR/$file" ]; then
    echo "    missing: $file (check the pinned zsign revision and project.yml)" >&2
    exit 1
  fi
done

echo "==> Fetching OpenSSL headers from SwiftPM revision $OPENSSL_REF"
TMP_OPENSSL="$(mktemp -d)"
trap 'rm -rf -- "$TMP_OPENSSL"' EXIT
git init -q "$TMP_OPENSSL"
git -C "$TMP_OPENSSL" remote add origin "$OPENSSL_REPO"
git -C "$TMP_OPENSSL" config remote.origin.promisor true
git -C "$TMP_OPENSSL" config remote.origin.partialclonefilter blob:none
git -C "$TMP_OPENSSL" -c protocol.version=2 fetch -q --depth 1 --filter=blob:none origin "$OPENSSL_REF"
test "$(git -C "$TMP_OPENSSL" rev-parse FETCH_HEAD)" = "$OPENSSL_REF"
git -C "$TMP_OPENSSL" sparse-checkout set --cone "$OPENSSL_HEADERS"
git -C "$TMP_OPENSSL" checkout -q --detach FETCH_HEAD
HEADERS_SRC="$TMP_OPENSSL/$OPENSSL_HEADERS"
for header in ssl.h opensslv.h pkcs12.h x509.h; do
  if [ ! -s "$HEADERS_SRC/$header" ]; then
    echo "    Missing $header in the pinned OpenSSL iOS framework" >&2
    exit 1
  fi
done
rm -rf -- "$VENDOR/openssl-include"
mkdir -p "$OPENSSL_INCLUDE_DIR"
cp "$HEADERS_SRC"/*.h "$OPENSSL_INCLUDE_DIR/"
# Framework headers use <OpenSSL/...>, while zsign uses <openssl/...>.
# Both spellings resolve automatically on a case-insensitive filesystem.
if [ ! -e "$VENDOR/openssl-include/OpenSSL" ]; then
  ln -s openssl "$VENDOR/openssl-include/OpenSSL"
fi

echo
echo "Done. Now run:"
echo "  xcodegen generate && open SwiftIPA.xcodeproj    (Xcode)"
echo "  Scripts/xtool-build.sh                           (xtool, e.g. on Linux)"
