#!/bin/zsh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
VERSION="$(tr -d '[:space:]' < "$ROOT/VERSION")"
BUILD_DIR="$ROOT/build"
APP="$BUILD_DIR/kranval audio.app"
CONTENTS="$APP/Contents"
RESOURCES="$CONTENTS/Resources"
SUPPORT="$RESOURCES/kranval-audio-support"
PYTHON_BUNDLE="$RESOURCES/embedded-python"
HELPERS="$CONTENTS/Helpers"
FFMPEG="$HELPERS/ffmpeg"
ICONSET="$BUILD_DIR/kranval-audio.iconset"
ICON_PNG="$ROOT/Resources/kranval-icon.png"

SIGNING_IDENTITY=""
if [[ -v KRANVAL_SIGNING_IDENTITY ]]; then SIGNING_IDENTITY="$KRANVAL_SIGNING_IDENTITY"; fi

for tool in swiftc sips iconutil ditto codesign; do
  command -v "$tool" >/dev/null 2>&1 || { echo "Required macOS tool not found: $tool"; exit 1; }
done

[[ -f "$ICON_PNG" ]] || { echo "App icon not found: $ICON_PNG"; exit 1; }
[[ -f "$ROOT/Sources/AudioConverter.swift" ]] || { echo "AudioConverter.swift not found."; exit 1; }

# Build or reuse the pinned, relocatable CPython runtime, Python wheels, and
# an LGPL-only FFmpeg helper targeting the advertised macOS 14 minimum.
"$ROOT/Scripts/build_python_runtime.sh"
"$ROOT/Scripts/build_ffmpeg.sh"

if [[ ! -x "$BUILD_DIR/python-runtime/python/bin/python3.12" || ! -d "$BUILD_DIR/python-runtime/site-packages" ]]; then
  echo "Embedded Python runtime is incomplete."
  exit 1
fi

echo "Generating kranval audio icon set…"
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
mkdir -p "$CONTENTS/MacOS" "$RESOURCES/Legal" "$SUPPORT" "$PYTHON_BUNDLE" "$HELPERS"

echo "Compiling kranval audio $VERSION…"
swiftc -parse-as-library -O \
  -target arm64-apple-macosx14.0 \
  -framework SwiftUI \
  -framework AppKit \
  -framework UniformTypeIdentifiers \
  -framework AVFoundation \
  -framework CoreMedia \
  -framework AudioToolbox \
  "$ROOT/Sources/KranvalApp.swift" \
  "$ROOT/Sources/AudioConverter.swift" \
  -o "$CONTENTS/MacOS/kranvalAudio"

cp "$ROOT/Resources/Info.plist.template" "$CONTENTS/Info.plist"
/usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString $VERSION" "$CONTENTS/Info.plist"
/usr/libexec/PlistBuddy -c "Set :CFBundleVersion $VERSION" "$CONTENTS/Info.plist"

iconutil -c icns "$ICONSET" -o "$RESOURCES/AppIcon.icns"
cp "$ICON_PNG" "$RESOURCES/kranval-audio-icon.png"

# Only Python source modules are placed beside the app. The interpreter and
# Python interpreter and packages are embedded under Contents/Resources/embedded-python.
cp "$ROOT/Backend/backend.py" "$SUPPORT/backend.py"
cp "$ROOT/Backend/model_manager.py" "$SUPPORT/model_manager.py"

# ditto preserves executable modes, framework symlinks, and resource metadata.
ditto "$BUILD_DIR/python-runtime/python" "$PYTHON_BUNDLE"
mkdir -p "$PYTHON_BUNDLE/site-packages"
ditto "$BUILD_DIR/python-runtime/site-packages" "$PYTHON_BUNDLE/site-packages"
"$ROOT/Scripts/prune_embedded_python.sh" "$PYTHON_BUNDLE"

install -m 755 "$BUILD_DIR/ffmpeg/ffmpeg" "$FFMPEG"

cp "$ROOT/LICENSE" "$RESOURCES/Legal/PROJECT-LICENSE.txt"
cp "$ROOT/PRIVACY.md" "$RESOURCES/Legal/PRIVACY.md"
cp "$ROOT/THIRD_PARTY_NOTICES.md" "$RESOURCES/Legal/THIRD_PARTY_NOTICES.md"
cp "$BUILD_DIR/ffmpeg/COPYING.LGPLv2.1" "$RESOURCES/Legal/FFMPEG-LGPL-2.1.txt"
cp "$BUILD_DIR/ffmpeg/FFMPEG-BUILD-INFO.txt" "$RESOURCES/Legal/FFMPEG-BUILD-INFO.txt"
cp "$PYTHON_BUNDLE/lib/python3.12/LICENSE.txt" "$RESOURCES/Legal/CPYTHON-LICENSE.txt"
cp "$ROOT/Resources/PYTHON-BUILD-STANDALONE-MPL-2.0.txt" "$RESOURCES/Legal/PYTHON-BUILD-STANDALONE-MPL-2.0.txt"
chmod 755 "$CONTENTS/MacOS/kranvalAudio"

BUNDLED_PYTHON="$PYTHON_BUNDLE/bin/python3.12"
BUNDLED_SITE="$PYTHON_BUNDLE/site-packages"
PYTHONPATH="$BUNDLED_SITE" "$BUNDLED_PYTHON" - <<'PY'
import mlx.core as mx
import mlx_qwen3_asr
import torch
import whisper
print("Bundled Whisper, PyTorch, MLX Metal, and Qwen3-ASR verified.")
PY

# Sign only actual Mach-O binaries inside the embedded runtime. --deep also
# descends into Python *.dist-info metadata directories and misidentifies them
# as code bundles, so nested code is signed explicitly before the outer app.
echo "Signing embedded Python binaries…"
while IFS= read -r -d '' candidate; do
  description="$(file -b "$candidate")"
  [[ "$description" == *Mach-O* ]] || continue
  if [[ -n "$SIGNING_IDENTITY" ]]; then
    codesign --force --options runtime --timestamp --sign "$SIGNING_IDENTITY" "$candidate"
  else
    codesign --force --sign - "$candidate"
  fi
done < <(find "$PYTHON_BUNDLE" -type f -print0)

if [[ -n "$SIGNING_IDENTITY" ]]; then
  codesign --force --options runtime --timestamp --sign "$SIGNING_IDENTITY" "$FFMPEG"
else
  codesign --force --sign - "$FFMPEG"
fi

if [[ -n "$SIGNING_IDENTITY" ]]; then
  echo "Signing kranval audio with Developer ID and Hardened Runtime…"
  codesign --force --options runtime --timestamp --identifier "com.kranval.audio-transcriber" --sign "$SIGNING_IDENTITY" "$APP"
else
  echo "Signing local development build with an ad-hoc signature…"
  codesign --force --identifier "com.kranval.audio-transcriber" --sign - "$APP"
fi
codesign --verify --deep --strict "$APP"

APP_SIZE="$(du -sh "$APP" | awk '{print $1}')"
echo
echo "App built: $APP"
echo "Product name: kranval audio"
echo "Bundle ID: com.kranval.audio-transcriber (kept for update compatibility)"
echo "Minimum macOS: 14.0"
echo "Architecture: Apple Silicon arm64"
echo "Embedded CPython: $("$BUNDLED_PYTHON" --version 2>&1)"
echo "Embedded Python packages: Whisper / PyTorch / MLX / Qwen3-ASR"
echo "Bundled media fallback: FFmpeg $("$FFMPEG" -version | sed -n '1s/.*version //p' | cut -d' ' -f1) (LGPL 2.1, macOS 14+)"
echo "External runtime installers: none"
echo "External FFmpeg install: none"
echo "App bundle size: $APP_SIZE"
if [[ -n "$SIGNING_IDENTITY" ]]; then
  echo "Signature: Developer ID / Hardened Runtime"
else
  echo "Signature: ad-hoc (development only)"
fi
