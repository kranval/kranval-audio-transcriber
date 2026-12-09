#!/bin/zsh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
VERSION="$(tr -d '[:space:]' < "$ROOT/VERSION")"
BUILD_DIR="$ROOT/build"
APP="$BUILD_DIR/kranval.app"
CONTENTS="$APP/Contents"
RESOURCES="$CONTENTS/Resources"
SUPPORT="$RESOURCES/kranval-support"
ICONSET="$BUILD_DIR/kranval.iconset"
ICON_PNG="$ROOT/Resources/kranval-icon.png"
SIGNING_IDENTITY=""
if [[ -v KRANVAL_SIGNING_IDENTITY ]]; then
  SIGNING_IDENTITY="$KRANVAL_SIGNING_IDENTITY"
fi

command -v swiftc >/dev/null 2>&1 || {
  echo "Swift compiler not found. Install Xcode or Command Line Tools."
  exit 1
}
command -v sips >/dev/null 2>&1 || {
  echo "sips not found. Install macOS Command Line Tools."
  exit 1
}
command -v iconutil >/dev/null 2>&1 || {
  echo "iconutil not found. Install macOS Command Line Tools."
  exit 1
}

echo "Generating kranval icon set…"
swift "$ROOT/Scripts/generate_icon.swift" "$ICON_PNG"
rm -rf "$ICONSET"
mkdir -p "$ICONSET"

make_icon() {
  local pixels="$1"
  local filename="$2"
  sips -z "$pixels" "$pixels" "$ICON_PNG" --out "$ICONSET/$filename" >/dev/null
}

make_icon 16   icon_16x16.png
make_icon 32   icon_16x16@2x.png
make_icon 32   icon_32x32.png
make_icon 64   icon_32x32@2x.png
make_icon 128  icon_128x128.png
make_icon 256  icon_128x128@2x.png
make_icon 256  icon_256x256.png
make_icon 512  icon_256x256@2x.png
make_icon 512  icon_512x512.png
make_icon 1024 icon_512x512@2x.png

rm -rf "$APP"
mkdir -p "$CONTENTS/MacOS" "$SUPPORT" "$RESOURCES/Legal"

echo "Compiling kranval $VERSION…"
swiftc -parse-as-library -O \
  -target arm64-apple-macosx14.0 \
  -framework SwiftUI \
  -framework AppKit \
  -framework UniformTypeIdentifiers \
  "$ROOT/Sources/KranvalApp.swift" \
  -o "$CONTENTS/MacOS/kranval"

cp "$ROOT/Resources/Info.plist.template" "$CONTENTS/Info.plist"
/usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString $VERSION" "$CONTENTS/Info.plist"
/usr/libexec/PlistBuddy -c "Set :CFBundleVersion $VERSION" "$CONTENTS/Info.plist"

iconutil -c icns "$ICONSET" -o "$RESOURCES/AppIcon.icns"
cp "$ICON_PNG" "$RESOURCES/kranval-icon.png"

cp "$ROOT/Backend/backend.py" "$SUPPORT/backend.py"
cp "$ROOT/Backend/model_manager.py" "$SUPPORT/model_manager.py"
cp "$ROOT/Scripts/run_transcription.sh" "$SUPPORT/run_transcription.sh"
cp "$ROOT/Scripts/manage_model.sh" "$SUPPORT/manage_model.sh"
cp "$ROOT/Scripts/build_whisper_wheel.sh" "$SUPPORT/build_whisper_wheel.sh"
cp "$ROOT/requirements.lock.txt" "$SUPPORT/requirements.txt"
cp "$ROOT/LICENSE" "$RESOURCES/Legal/LICENSE"
cp "$ROOT/PRIVACY.md" "$RESOURCES/Legal/PRIVACY.md"
cp "$ROOT/THIRD_PARTY_NOTICES.md" "$RESOURCES/Legal/THIRD_PARTY_NOTICES.md"
chmod 755 "$CONTENTS/MacOS/kranval" "$SUPPORT/"*.sh

if [[ -n "$SIGNING_IDENTITY" ]]; then
  echo "Signing with Developer ID and Hardened Runtime…"
  codesign --force --deep \
    --options runtime \
    --timestamp \
    --sign "$SIGNING_IDENTITY" \
    "$APP"
else
  echo "Signing local development build with ad-hoc signature…"
  codesign --force --deep --sign - "$APP"
fi
codesign --verify --deep --strict "$APP"

echo
echo "App built:"
echo "  $APP"
echo
echo "Display name: kranval"
echo "Bundle ID: com.kranval.audio-transcriber"
echo "Minimum macOS: 14.0"
echo "Architecture: Apple Silicon arm64"
echo "Icon: embedded AppIcon.icns"
if [[ -n "$SIGNING_IDENTITY" ]]; then
  echo "Signature: Developer ID / Hardened Runtime"
else
  echo "Signature: ad-hoc (development only)"
fi
