#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BUILD_DIR="$ROOT_DIR/build"
DERIVED_DIR="$BUILD_DIR/DerivedData"
PAYLOAD_DIR="$BUILD_DIR/Payload"
IPA_PATH="$BUILD_DIR/UXTrainer.ipa"

rm -rf "$BUILD_DIR"
mkdir -p "$PAYLOAD_DIR"

echo "==> Building unsigned UXTrainer.app for iphoneos..."
xcodebuild \
  -project "$ROOT_DIR/UXTrainer.xcodeproj" \
  -scheme UXTrainer \
  -configuration Release \
  -sdk iphoneos \
  -derivedDataPath "$DERIVED_DIR" \
  CODE_SIGNING_ALLOWED=NO \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGN_IDENTITY="" \
  AD_HOC_CODE_SIGNING_ALLOWED=NO \
  build

APP_PATH="$DERIVED_DIR/Build/Products/Release-iphoneos/UXTrainer.app"
if [ ! -d "$APP_PATH" ]; then
  echo "Error: UXTrainer.app not found at $APP_PATH"
  exit 1
fi

cp -R "$APP_PATH" "$PAYLOAD_DIR/UXTrainer.app"
(cd "$BUILD_DIR" && zip -qry "$IPA_PATH" Payload)

SIZE_BYTES="$(stat -f%z "$IPA_PATH")"
echo "==> Done: $IPA_PATH ($SIZE_BYTES bytes)"
