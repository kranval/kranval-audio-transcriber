#!/bin/zsh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
VERSION="$(tr -d '[:space:]' < "$ROOT/VERSION")"
DIST="$ROOT/dist"
APP="$ROOT/build/kranval audio.app"
DMG="$DIST/kranval-audio-$VERSION-AppleSilicon.dmg"
FFMPEG_SOURCE_NAME="ffmpeg-8.1.4.tar.xz"
FFMPEG_SIGNATURE_NAME="ffmpeg-8.1.4.tar.xz.asc"
FFMPEG_KEY_NAME="ffmpeg-devel.asc"
FFMPEG_SOURCE="$ROOT/build/ffmpeg/ffmpeg-8.1.4.tar.xz"
APP_ZIP="$DIST/kranval-audio-$VERSION-app-notarization.zip"

IDENTITY=""
PROFILE="KRANVAL_NOTARY"
NOTARY_KEYCHAIN=""
if [[ -v KRANVAL_SIGNING_IDENTITY ]]; then IDENTITY="$KRANVAL_SIGNING_IDENTITY"; fi
if [[ -v KRANVAL_NOTARY_PROFILE ]]; then PROFILE="$KRANVAL_NOTARY_PROFILE"; fi
if [[ -v KRANVAL_NOTARY_KEYCHAIN ]]; then NOTARY_KEYCHAIN="$KRANVAL_NOTARY_KEYCHAIN"; fi
export KRANVAL_SIGNING_IDENTITY="$IDENTITY"

[[ -n "$IDENTITY" ]] || {
  echo "KRANVAL_SIGNING_IDENTITY is required. Use a Developer ID Application certificate."
  exit 2
}
if ! security find-identity -v -p codesigning | grep -F "Developer ID Application:" | grep -F "$IDENTITY" >/dev/null; then
  echo "The requested signing identity is not an available Developer ID Application certificate:"
  echo "  $IDENTITY"
  security find-identity -v -p codesigning || true
  exit 2
fi
command -v xcrun >/dev/null 2>&1 || { echo "Xcode command line tools are required."; exit 2; }
xcrun --find notarytool >/dev/null
xcrun --find stapler >/dev/null

if [[ -n "$NOTARY_KEYCHAIN" ]]; then
  xcrun notarytool history --keychain-profile "$PROFILE" --keychain "$NOTARY_KEYCHAIN" >/dev/null
else
  xcrun notarytool history --keychain-profile "$PROFILE" >/dev/null
fi

mkdir -p "$DIST"
rm -f "$APP_ZIP" "$DMG"

echo "0/6 Audit runtime dependencies and generate CycloneDX SBOM…"
AUDIT_TEMP="$(mktemp -d "$TMPDIR/kranval-sbom.XXXXXX")"
trap 'rm -rf "$AUDIT_TEMP"' EXIT
AUDIT_PYTHON="$(command -v python3.12 || true)"
[[ -n "$AUDIT_PYTHON" ]] || { echo "Python 3.12 is required to audit the locked runtime dependencies."; exit 2; }
"$AUDIT_PYTHON" -m venv "$AUDIT_TEMP/venv"
"$AUDIT_TEMP/venv/bin/python" -m pip install pip-audit
"$AUDIT_TEMP/venv/bin/pip-audit" -r "$ROOT/requirements.lock.txt" --progress-spinner off
SBOM="$DIST/kranval-audio-$VERSION-sbom.cdx.json"
"$AUDIT_TEMP/venv/bin/pip-audit" -r "$ROOT/requirements.lock.txt" --format cyclonedx-json --output "$SBOM" --progress-spinner off
"$AUDIT_TEMP/venv/bin/python" "$ROOT/Scripts/augment_sbom.py" "$SBOM"
rm -rf "$AUDIT_TEMP"
trap - EXIT

echo "1/6 Build and sign the app with Developer ID…"
"$ROOT/Scripts/build_app.sh"
codesign --verify --deep --strict --verbose=2 "$APP"

echo "2/6 Submit the app bundle for notarization…"
ditto -c -k --keepParent "$APP" "$APP_ZIP"
if [[ -n "$NOTARY_KEYCHAIN" ]]; then
  xcrun notarytool submit "$APP_ZIP" --keychain-profile "$PROFILE" --keychain "$NOTARY_KEYCHAIN" --wait
else
  xcrun notarytool submit "$APP_ZIP" --keychain-profile "$PROFILE" --wait
fi

echo "3/6 Staple and validate the app ticket…"
xcrun stapler staple "$APP"
xcrun stapler validate "$APP"
rm -f "$APP_ZIP"

echo "4/6 Create the distribution DMG…"
KRANVAL_SKIP_BUILD=1 "$ROOT/Scripts/package_dmg.sh"
[[ -f "$DMG" ]] || { echo "DMG was not created: $DMG"; exit 1; }
[[ -s "$FFMPEG_SOURCE" ]] || { echo "FFmpeg source archive is missing: $FFMPEG_SOURCE"; exit 2; }
cp "$FFMPEG_SOURCE" "$DIST/$FFMPEG_SOURCE_NAME"
cp "$ROOT/build/ffmpeg/$FFMPEG_SIGNATURE_NAME" "$DIST/$FFMPEG_SIGNATURE_NAME"
cp "$ROOT/build/ffmpeg/$FFMPEG_KEY_NAME" "$DIST/$FFMPEG_KEY_NAME"

echo "5/6 Sign, notarize, and staple the DMG…"
codesign --force --timestamp --sign "$IDENTITY" "$DMG"
codesign --verify --verbose=2 "$DMG"
if [[ -n "$NOTARY_KEYCHAIN" ]]; then
  xcrun notarytool submit "$DMG" --keychain-profile "$PROFILE" --keychain "$NOTARY_KEYCHAIN" --wait
else
  xcrun notarytool submit "$DMG" --keychain-profile "$PROFILE" --wait
fi
xcrun stapler staple "$DMG"
xcrun stapler validate "$DMG"

echo "6/6 Verify Gatekeeper assessment and create checksum…"
spctl --assess --type execute --verbose=4 "$APP"
shasum -a 256 "$DMG" "$SBOM" "$DIST/$FFMPEG_SOURCE_NAME" "$DIST/$FFMPEG_SIGNATURE_NAME" "$DIST/$FFMPEG_KEY_NAME" > "$DIST/SHA256SUMS.txt"

echo
echo "Notarized release artifacts:"
echo "  $DMG"
echo "  $SBOM"
echo "  $DIST/$FFMPEG_SOURCE_NAME"
echo "  $DIST/$FFMPEG_SIGNATURE_NAME"
echo "  $DIST/$FFMPEG_KEY_NAME"
echo "  $DIST/SHA256SUMS.txt"
echo
echo "The app and disk image have been signed, notarized, and stapled."
