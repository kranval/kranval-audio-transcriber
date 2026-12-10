#!/bin/zsh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
VERSION="$(tr -d '[:space:]' < "$ROOT/VERSION")"
DIST="$ROOT/dist"
DMG_NAME="kranval-audio-$VERSION-AppleSilicon.dmg"
SBOM_NAME="kranval-audio-$VERSION-sbom.cdx.json"
FFMPEG_SOURCE_NAME="ffmpeg-8.1.4.tar.xz"
FFMPEG_SIGNATURE_NAME="ffmpeg-8.1.4.tar.xz.asc"
FFMPEG_KEY_NAME="ffmpeg-devel.asc"
FFMPEG_SOURCE="$ROOT/build/ffmpeg/ffmpeg-8.1.4.tar.xz"

mkdir -p "$DIST"
rm -f "$DIST/$DMG_NAME" "$DIST/$SBOM_NAME" "$DIST/$FFMPEG_SOURCE_NAME" "$DIST/$FFMPEG_SIGNATURE_NAME" "$DIST/$FFMPEG_KEY_NAME" "$DIST/SHA256SUMS.txt"

AUDIT_TEMP="$(mktemp -d "${TMPDIR:-/tmp}/kranval-unsigned-audit.XXXXXX")"
trap 'rm -rf "$AUDIT_TEMP"' EXIT
AUDIT_PYTHON="$(command -v python3.12 || true)"
[[ -n "$AUDIT_PYTHON" ]] || { echo "Python 3.12 is required to audit the locked runtime dependencies."; exit 2; }
"$AUDIT_PYTHON" -m venv "$AUDIT_TEMP/venv"
"$AUDIT_TEMP/venv/bin/python" -m pip install pip-audit
"$AUDIT_TEMP/venv/bin/pip-audit" -r "$ROOT/requirements.lock.txt" --progress-spinner off
"$AUDIT_TEMP/venv/bin/pip-audit" -r "$ROOT/requirements.lock.txt" --format cyclonedx-json --output "$DIST/$SBOM_NAME" --progress-spinner off
"$AUDIT_TEMP/venv/bin/python" "$ROOT/Scripts/augment_sbom.py" "$DIST/$SBOM_NAME"
rm -rf "$AUDIT_TEMP"
trap - EXIT

"$ROOT/Scripts/package_dmg.sh"
[[ -f "$DIST/$DMG_NAME" ]] || { echo "DMG was not created: $DIST/$DMG_NAME"; exit 2; }
[[ -s "$FFMPEG_SOURCE" ]] || { echo "FFmpeg source archive is missing: $FFMPEG_SOURCE"; exit 2; }
cp "$FFMPEG_SOURCE" "$DIST/$FFMPEG_SOURCE_NAME"
cp "$ROOT/build/ffmpeg/$FFMPEG_SIGNATURE_NAME" "$DIST/$FFMPEG_SIGNATURE_NAME"
cp "$ROOT/build/ffmpeg/$FFMPEG_KEY_NAME" "$DIST/$FFMPEG_KEY_NAME"
(
  cd "$DIST"
  shasum -a 256 "$DMG_NAME" "$SBOM_NAME" "$FFMPEG_SOURCE_NAME" "$FFMPEG_SIGNATURE_NAME" "$FFMPEG_KEY_NAME" > SHA256SUMS.txt
)

echo
echo "Unsigned release artifacts:"
echo "  $DIST/$DMG_NAME"
echo "  $DIST/$SBOM_NAME"
echo "  $DIST/$FFMPEG_SOURCE_NAME"
echo "  $DIST/$FFMPEG_SIGNATURE_NAME"
echo "  $DIST/$FFMPEG_KEY_NAME"
echo "  $DIST/SHA256SUMS.txt"
echo
echo "kranval audio is ad-hoc signed and has not been notarized. Gatekeeper approval is expected."
