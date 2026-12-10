#!/bin/zsh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BUILD_DIR="$ROOT/build/python-runtime"
PYTHON_ROOT="$BUILD_DIR/python"
PYTHON="$PYTHON_ROOT/bin/python3.12"
SITE_PACKAGES="$BUILD_DIR/site-packages"
WHEELS="$BUILD_DIR/wheels"
MARKER="$BUILD_DIR/requirements.sha256"
REQUIREMENTS="$ROOT/requirements.lock.txt"

PYTHON_VERSION="3.12.16"
PYTHON_RELEASE="20261208"
ARCHIVE_NAME="cpython-$PYTHON_VERSION+$PYTHON_RELEASE-aarch64-apple-darwin-install_only_stripped.tar.gz"
ARCHIVE="$BUILD_DIR/$ARCHIVE_NAME"
DOWNLOAD_URL="https://github.com/astral-sh/python-build-standalone/releases/download/$PYTHON_RELEASE/cpython-$PYTHON_VERSION%2B$PYTHON_RELEASE-aarch64-apple-darwin-install_only_stripped.tar.gz"
ARCHIVE_SHA256="141b69743c3d14686cce46e5264152f8f906ae31d41b2d8e2987542606ce24c9"
LOCK_SHA256="$(shasum -a 256 "$REQUIREMENTS" | awk '{print $1}')"

[[ "$(uname -m)" == "arm64" ]] || { echo "kranval audio requires Apple Silicon (M1 or newer)."; exit 2; }
MACOS_MAJOR="$(sw_vers -productVersion | cut -d. -f1)"
(( MACOS_MAJOR >= 14 )) || { echo "kranval audio requires macOS 14 or newer."; exit 2; }

mkdir -p "$BUILD_DIR"

if [[ -x "$PYTHON" && -d "$SITE_PACKAGES" && -f "$MARKER" ]] && [[ "$(cat "$MARKER")" == "$LOCK_SHA256" ]]; then
  if PYTHONPATH="$SITE_PACKAGES" "$PYTHON" -c 'import whisper, torch, mlx.core, mlx_qwen3_asr, huggingface_hub' >/dev/null 2>&1; then
    echo "Embedded CPython runtime is up to date."
    exit 0
  fi
fi

if [[ ! -s "$ARCHIVE" ]] || [[ "$(shasum -a 256 "$ARCHIVE" | awk '{print $1}')" != "$ARCHIVE_SHA256" ]]; then
  rm -f "$ARCHIVE"
  echo "Downloading pinned CPython $PYTHON_VERSION runtime…"
  curl -fL --retry 3 --retry-delay 2 "$DOWNLOAD_URL" -o "$ARCHIVE"
fi
ACTUAL_SHA="$(shasum -a 256 "$ARCHIVE" | awk '{print $1}')"
[[ "$ACTUAL_SHA" == "$ARCHIVE_SHA256" ]] || { echo "CPython runtime archive checksum mismatch."; exit 2; }

if [[ ! -x "$PYTHON" ]]; then
  rm -rf "$PYTHON_ROOT"
  mkdir -p "$BUILD_DIR/extract"
  tar -xzf "$ARCHIVE" -C "$BUILD_DIR/extract"
  [[ -x "$BUILD_DIR/extract/python/bin/python3.12" ]] || { echo "Unexpected CPython archive layout."; exit 2; }
  mv "$BUILD_DIR/extract/python" "$PYTHON_ROOT"
  rm -rf "$BUILD_DIR/extract"
fi

rm -rf "$SITE_PACKAGES" "$WHEELS"
mkdir -p "$SITE_PACKAGES" "$WHEELS"

# Whisper 20240930 is built into a local wheel with a build-only compatibility
# shim. No Homebrew Python or global package installation is used.
echo "Building the pinned Whisper wheel…"
"$ROOT/Scripts/build_whisper_wheel.sh" "$PYTHON" "$WHEELS"

# Resolve wheels as if the app were running on the declared minimum OS, even
# when this build machine is on a newer macOS. This prevents MLX from silently
# selecting a macOS 26-only wheel while the app still advertises macOS 14+.
echo "Downloading binary dependencies for macOS 14 / Apple Silicon…"
"$PYTHON" -m pip download \
  --disable-pip-version-check \
  --only-binary=:all: \
  --platform macosx_14_0_arm64 \
  --python-version 3.12 \
  --implementation cp \
  --abi cp312 --abi none \
  --find-links "$WHEELS" \
  --dest "$WHEELS" \
  --requirement "$REQUIREMENTS"

# Install only from the platform-filtered local wheelhouse. There is no package
# manager prompt at app launch and the installed libraries live inside the app.
echo "Installing the embedded runtime…"
"$PYTHON" -m pip install \
  --disable-pip-version-check \
  --no-index \
  --no-warn-script-location \
  --find-links "$WHEELS" \
  --target "$SITE_PACKAGES" \
  --requirement "$REQUIREMENTS"

PYTHONPATH="$SITE_PACKAGES" "$PYTHON" -m pip check
PYTHONPATH="$SITE_PACKAGES" "$PYTHON" - <<'PY'
import sys
import mlx.core as mx
import mlx_qwen3_asr
import torch
import whisper
import huggingface_hub

print("CPython:", sys.version.split()[0])
print("Whisper:", whisper.__file__)
print("PyTorch:", torch.__version__)
print("MLX:", mx.__version__)
print("MLX Metal: available")
print("Qwen3-ASR:", mlx_qwen3_asr.__file__)
print("Hugging Face Hub:", huggingface_hub.__version__)
PY

printf '%s\n' "$LOCK_SHA256" > "$MARKER"
echo "Embedded CPython runtime is ready: $BUILD_DIR"
echo "Installed Python packages: $SITE_PACKAGES"
