#!/usr/bin/env bash
# Builds Veyra as an unsigned IPA on macOS.
# Usage: bash scripts/build-unsigned-ipa.sh
set -euo pipefail

cd "$(dirname "$0")/.."

if ! command -v xcodegen >/dev/null 2>&1; then
  echo "XcodeGen not found. Installing with Homebrew..."
  brew install xcodegen
fi

echo "Generating Xcode project..."
xcodegen generate

echo "Building unsigned app..."
set -o pipefail
xcodebuild \
  -project Veyra.xcodeproj \
  -scheme Veyra \
  -configuration Release \
  -sdk iphoneos \
  -destination 'generic/platform=iOS' \
  -derivedDataPath build \
  CODE_SIGNING_ALLOWED=NO \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGN_IDENTITY="" \
  CODE_SIGN_ENTITLEMENTS="" \
  build | tee xcodebuild.log

APP_PATH="build/Build/Products/Release-iphoneos/Veyra.app"
if [ ! -d "$APP_PATH" ]; then
  echo "Build finished but $APP_PATH was not found." >&2
  exit 1
fi

# Version comes from project.yml: MARKETING_VERSION 0.7.0 -> Veyra-0.7.ipa
FULL_VERSION="$(grep -m1 'MARKETING_VERSION' project.yml | sed -E 's/.*"([^"]+)".*/\1/')"
VERSION="${FULL_VERSION%.0}"
IPA_NAME="Veyra-${VERSION}.ipa"

echo "Packaging unsigned IPA as ${IPA_NAME}..."
rm -rf Payload "$IPA_NAME"
mkdir -p Payload
cp -R "$APP_PATH" Payload/Veyra.app
zip -r -y "$IPA_NAME" Payload >/dev/null
rm -rf Payload

echo ""
echo "Done: $(pwd)/${IPA_NAME}"
echo "It is unsigned — sign it with your own Apple developer account using Sideloadly, AltStore, ESign, or Xcode."
