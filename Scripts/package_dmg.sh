#!/bin/zsh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
VERSION="$(tr -d '[:space:]' < "$ROOT/VERSION")"
DIST="$ROOT/dist"
STAGE="$ROOT/build/dmg-stage"
APP="$ROOT/build/kranval.app"
DMG="$DIST/kranval-$VERSION-AppleSilicon.dmg"
SKIP_BUILD=0
if [[ -v KRANVAL_SKIP_BUILD ]]; then
  SKIP_BUILD="$KRANVAL_SKIP_BUILD"
fi

if [[ "$SKIP_BUILD" != "1" ]]; then
  "$ROOT/Scripts/build_app.sh"
fi
[[ -d "$APP" ]] || { echo "App bundle not found: $APP"; exit 1; }

mkdir -p "$DIST"
rm -rf "$STAGE"
mkdir -p "$STAGE"
cp -R "$APP" "$STAGE/kranval.app"
ln -s /Applications "$STAGE/Applications"
cp "$ROOT/Scripts/install_runtime.command" "$STAGE/Install dependencies.command"
cp "$ROOT/docs/INSTALL.md" "$STAGE/Инструкция.md"
cp "$ROOT/LICENSE" "$STAGE/LICENSE"
cp "$ROOT/PRIVACY.md" "$STAGE/PRIVACY.md"
cp "$ROOT/THIRD_PARTY_NOTICES.md" "$STAGE/THIRD_PARTY_NOTICES.md"
chmod 755 "$STAGE/Install dependencies.command"

SIGNING_IDENTITY=""
if [[ -v KRANVAL_SIGNING_IDENTITY ]]; then
  SIGNING_IDENTITY="$KRANVAL_SIGNING_IDENTITY"
fi
if [[ -n "$SIGNING_IDENTITY" ]]; then
  codesign --force --timestamp --identifier com.kranval.install-runtime --sign "$SIGNING_IDENTITY" "$STAGE/Install dependencies.command"
  codesign --verify --strict "$STAGE/Install dependencies.command"
fi

hdiutil create \
  -volname "kranval $VERSION" \
  -srcfolder "$STAGE" \
  -ov \
  -format UDZO \
  "$DMG"

echo "Created DMG: $DMG"
echo "This package is ad-hoc signed. The unsigned public release is not notarized by Apple."
