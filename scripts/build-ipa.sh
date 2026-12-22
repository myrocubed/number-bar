#!/usr/bin/env bash
# builds an unsigned ipa, sidestore signs it when installing. needs a mac with xcode and xcodegen
set -euo pipefail
cd "$(dirname "$0")/.."

mkdir -p build/generated artifacts
xcodegen generate

if ! xcodebuild -project NumberBar.xcodeproj -scheme NumberBar -configuration Release \
    -sdk iphoneos -destination 'generic/platform=iOS' -derivedDataPath build/derived \
    CODE_SIGNING_ALLOWED=NO build > build/xcodebuild.log 2>&1; then
    # shows the errors on the run page
    grep -E "error:" build/xcodebuild.log | sort -u | head -20 | sed 's/^/::error::/' || true
    tail -60 build/xcodebuild.log
    exit 1
fi

app=build/derived/Build/Products/Release-iphoneos/NumberBar.app
rm -rf build/Payload artifacts/NumberBar-unsigned.ipa
mkdir build/Payload
cp -R "$app" build/Payload/
(cd build && zip -qry ../artifacts/NumberBar-unsigned.ipa Payload)

python3 scripts/check_ipa.py artifacts/NumberBar-unsigned.ipa
