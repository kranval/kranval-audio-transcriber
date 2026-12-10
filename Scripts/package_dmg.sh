#!/bin/zsh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
VERSION="$(tr -d '[:space:]' < "$ROOT/VERSION")"
DIST="$ROOT/dist"
STAGE="$ROOT/build/dmg-stage"
APP="$ROOT/build/kranval audio.app"
DMG="$DIST/kranval-audio-$VERSION-AppleSilicon.dmg"

SKIP_BUILD=0
if [[ -v KRANVAL_SKIP_BUILD ]]; then SKIP_BUILD="$KRANVAL_SKIP_BUILD"; fi
if [[ "$SKIP_BUILD" != "1" ]]; then "$ROOT/Scripts/build_app.sh"; fi
[[ -d "$APP" ]] || { echo "App bundle not found: $APP"; exit 1; }

mkdir -p "$DIST"
rm -rf "$STAGE"
mkdir -p "$STAGE"
ditto "$APP" "$STAGE/kranval audio.app"
ln -s /Applications "$STAGE/Applications"

# The DMG intentionally contains one application only. Python, model runtime
# libraries, FFmpeg fallback, and legal notices are already inside the app.
hdiutil create \
  -volname "kranval audio $VERSION" \
  -srcfolder "$STAGE" \
  -ov \
  -format UDZO \
  "$DMG"

echo "Created DMG: $DMG"
echo "Product: kranval audio"
echo "One app bundle; no Homebrew, Python, FFmpeg or shell installer required."
echo "This package is ad-hoc signed and not notarized for this unsigned build."
