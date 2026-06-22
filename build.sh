#!/bin/bash
set -euo pipefail

APP_NAME="GhosttySwitcherPanel"
BUILD_DIR="build"
APP_BUNDLE="$BUILD_DIR/$APP_NAME.app"
SDK_PATH="$(xcrun --show-sdk-path)"

if [ -d "$BUILD_DIR" ]; then
  trash "$BUILD_DIR"
fi

mkdir -p "$APP_BUNDLE/Contents/MacOS"
mkdir -p "$APP_BUNDLE/Contents/Resources"

swiftc Sources/*.swift \
  -o "$APP_BUNDLE/Contents/MacOS/$APP_NAME" \
  -framework AppKit \
  -framework Carbon \
  -framework ApplicationServices \
  -sdk "$SDK_PATH" \
  -target arm64-apple-macos14.0 \
  -O

cp Info.plist "$APP_BUNDLE/Contents/"

codesign --force --deep --sign - "$APP_BUNDLE"

echo
echo "Built: $APP_BUNDLE"
echo "Run:   open $APP_BUNDLE"
