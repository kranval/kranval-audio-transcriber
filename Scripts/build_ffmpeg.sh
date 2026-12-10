#!/bin/zsh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BUILD_DIR="$ROOT/build/ffmpeg"
SOURCE_DIR="$BUILD_DIR/source"
SOURCE_ARCHIVE="$BUILD_DIR/ffmpeg-8.1.4.tar.xz"
SOURCE_URL="https://ffmpeg.org/releases/ffmpeg-8.1.4.tar.xz"
SOURCE_SIGNATURE="$BUILD_DIR/ffmpeg-8.1.4.tar.xz.asc"
SIGNING_KEY="$BUILD_DIR/ffmpeg-devel.asc"
SIGNING_KEY_URL="https://ffmpeg.org/ffmpeg-devel.asc"
SOURCE_SHA256="8155bdaf6640bfcec206d543a152832d1737a225eb64edf7d9e4f912f0f04bac"
SIGNING_KEY_FINGERPRINT="FCF986EA15E6E293A5644F10B4322F04D67658D8"
OUTPUT="$BUILD_DIR/ffmpeg"
VERSION="8.1.4"
MINIMUM_MACOS="14.0"

[[ "$(uname -m)" == "arm64" ]] || { echo "FFmpeg build requires Apple Silicon."; exit 2; }
MACOS_MAJOR="$(sw_vers -productVersion | cut -d. -f1)"
(( MACOS_MAJOR >= 14 )) || { echo "FFmpeg build requires macOS 14 or newer."; exit 2; }

mkdir -p "$BUILD_DIR"
if [[ ! -s "$SOURCE_ARCHIVE" ]] || [[ "$(shasum -a 256 "$SOURCE_ARCHIVE" | awk '{print $1}')" != "$SOURCE_SHA256" ]]; then
  rm -f "$SOURCE_ARCHIVE"
  echo "Downloading official FFmpeg $VERSION source…"
  curl -fL --retry 3 --retry-delay 2 "$SOURCE_URL" -o "$SOURCE_ARCHIVE"
fi
ACTUAL_SHA="$(shasum -a 256 "$SOURCE_ARCHIVE" | awk '{print $1}')"
[[ "$ACTUAL_SHA" == "$SOURCE_SHA256" ]] || { echo "FFmpeg source checksum mismatch."; exit 2; }

command -v gpg >/dev/null 2>&1 || { echo "GnuPG is required at build time to verify the official FFmpeg source signature."; exit 2; }
[[ -s "$SOURCE_SIGNATURE" ]] || curl -fL --retry 3 --retry-delay 2 "$SOURCE_URL.asc" -o "$SOURCE_SIGNATURE"
[[ -s "$SIGNING_KEY" ]] || curl -fL --retry 3 --retry-delay 2 "$SIGNING_KEY_URL" -o "$SIGNING_KEY"
VERIFY_HOME="$(mktemp -d "${TMPDIR:-/tmp}/cronval-ffmpeg-gpg.XXXXXX")"
trap 'rm -rf "$VERIFY_HOME"' EXIT
chmod 700 "$VERIFY_HOME"
GNUPGHOME="$VERIFY_HOME" gpg --batch --import "$SIGNING_KEY" >/dev/null
ACTUAL_FINGERPRINT="$(GNUPGHOME="$VERIFY_HOME" gpg --with-colons --fingerprint 2>/dev/null | awk -F: '$1 == "fpr" { print $10; exit }')"
[[ "$ACTUAL_FINGERPRINT" == "$SIGNING_KEY_FINGERPRINT" ]] || {
  echo "Unexpected FFmpeg release signing-key fingerprint: $ACTUAL_FINGERPRINT"
  exit 2
}
GNUPGHOME="$VERIFY_HOME" gpg --batch --verify "$SOURCE_SIGNATURE" "$SOURCE_ARCHIVE"
rm -rf "$VERIFY_HOME"
trap - EXIT

if [[ ! -f "$OUTPUT" ]] || ! "$OUTPUT" -hide_banner -version 2>/dev/null | grep -F "ffmpeg version $VERSION" >/dev/null || ! otool -l "$OUTPUT" 2>/dev/null | grep -F "minos $MINIMUM_MACOS" >/dev/null; then
  echo "Building FFmpeg $VERSION for macOS $MINIMUM_MACOS / Apple Silicon…"
  rm -rf "$SOURCE_DIR"
  mkdir -p "$SOURCE_DIR"
  tar -xJf "$SOURCE_ARCHIVE" -C "$SOURCE_DIR" --strip-components=1
  (
    cd "$SOURCE_DIR"
    export MACOSX_DEPLOYMENT_TARGET="$MINIMUM_MACOS"
    export CFLAGS="-O2 -arch arm64 -mmacosx-version-min=$MINIMUM_MACOS"
    export LDFLAGS="-arch arm64 -mmacosx-version-min=$MINIMUM_MACOS"
    ./configure \
      --disable-autodetect \
      --enable-zlib \
      --enable-runtime-cpudetect \
      --disable-doc \
      --disable-ffplay \
      --disable-ffprobe \
      --disable-debug \
      --enable-videotoolbox \
      --enable-audiotoolbox \
      --arch=arm64

    for flag in GPL NONFREE VERSION3; do
      grep -qx "#define CONFIG_${flag} 0" config.h || {
        echo "FFmpeg build is not LGPL 2.1 compatible: CONFIG_${flag} is enabled."
        exit 2
      }
    done

    JOBS="${KRANVAL_BUILD_JOBS:-4}"
    make -j"$JOBS" ffmpeg
  )
  install -m 755 "$SOURCE_DIR/ffmpeg" "$OUTPUT"
fi

# Confirm the executable is an arm64 macOS binary and targets macOS 14.
file "$OUTPUT" | grep -F 'Mach-O 64-bit executable arm64' >/dev/null || { echo "Unexpected FFmpeg binary format."; exit 2; }
otool -l "$OUTPUT" | grep -F "minos $MINIMUM_MACOS" >/dev/null || { echo "FFmpeg deployment target is not macOS $MINIMUM_MACOS."; exit 2; }
"$OUTPUT" -hide_banner -version | grep -F "ffmpeg version $VERSION" >/dev/null
BUILD_CONFIG="$("$OUTPUT" -hide_banner -buildconf 2>&1)"
for forbidden in --enable-gpl --enable-nonfree --enable-version3; do
  [[ "$BUILD_CONFIG" != *"$forbidden"* ]] || { echo "Forbidden FFmpeg option found: $forbidden"; exit 2; }
done

cp "$SOURCE_DIR/COPYING.LGPLv2.1" "$BUILD_DIR/COPYING.LGPLv2.1"
cat > "$BUILD_DIR/FFMPEG-BUILD-INFO.txt" <<INFO
FFmpeg $VERSION
Source: $SOURCE_URL
Source SHA-256: $SOURCE_SHA256
PGP signature: ffmpeg-8.1.4.tar.xz.asc
Signing key: ffmpeg-devel.asc
Signing key fingerprint: $SIGNING_KEY_FINGERPRINT
License: LGPL 2.1 or later (unmodified FFmpeg, no GPL/nonfree/version3 components)
Target: macOS $MINIMUM_MACOS, Apple Silicon arm64
Configure options: --disable-autodetect --enable-zlib --enable-runtime-cpudetect --disable-doc --disable-ffplay --disable-ffprobe --disable-debug --enable-videotoolbox --enable-audiotoolbox --arch=arm64
Build environment: MACOSX_DEPLOYMENT_TARGET=$MINIMUM_MACOS, CFLAGS=-O2 -arch arm64 -mmacosx-version-min=$MINIMUM_MACOS, LDFLAGS=-arch arm64 -mmacosx-version-min=$MINIMUM_MACOS
INFO

echo "FFmpeg ready: $OUTPUT"
echo "Source archive: $SOURCE_ARCHIVE"
echo "Official PGP signature: verified"
echo "Signing key fingerprint: $SIGNING_KEY_FINGERPRINT"
echo "Binary size: $(du -h "$OUTPUT" | awk '{print $1}')"
echo "Minimum macOS: $MINIMUM_MACOS"
echo "License: LGPL 2.1 (GPL / nonfree disabled)"
