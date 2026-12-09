#!/bin/zsh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
MACOS_MAJOR="$(sw_vers -productVersion | cut -d. -f1)"
if (( MACOS_MAJOR < 14 )); then
  echo "Для MLX/Qwen требуется macOS 14 или новее."
  exit 1
fi
SUPPORT="$HOME/Library/Application Support/kranval"
LEGACY_VENV="$HOME/Library/Application Support/AudioText/venv"
VENV="$SUPPORT/venv"

if ! command -v brew >/dev/null 2>&1; then
  echo "Homebrew не найден. Установи Homebrew: https://brew.sh/"
  exit 1
fi

if ! brew list --versions python@3.12 >/dev/null 2>&1; then
  echo "Устанавливаю Python 3.12 через Homebrew…"
  brew install python@3.12
fi

PYTHON="$(brew --prefix python@3.12)/bin/python3.12"
mkdir -p "$SUPPORT"

if [[ ! -x "$VENV/bin/python" && -x "$LEGACY_VENV/bin/python" ]]; then
  mkdir -p "$SUPPORT"
  ln -s "$LEGACY_VENV" "$VENV"
fi

if [[ ! -x "$VENV/bin/python" ]]; then
  "$PYTHON" -m venv "$VENV"
fi

BUILD_TEMP="$(mktemp -d "$TMPDIR/kranval-dev-install.XXXXXX")"
trap 'rm -rf "$BUILD_TEMP"' EXIT
"$ROOT/Scripts/build_whisper_wheel.sh" "$PYTHON" "$BUILD_TEMP/wheels"
"$VENV/bin/python" -m pip install --upgrade pip "setuptools==84.2.1" wheel
"$VENV/bin/python" -m pip install --no-build-isolation --find-links "$BUILD_TEMP/wheels" -r "$ROOT/requirements.lock.txt"

if ! command -v ffmpeg >/dev/null 2>&1; then
  echo "Устанавливаю FFmpeg…"
  brew install ffmpeg
fi

echo
echo "Готово. Python environment: $VENV"
echo "Теперь можно собирать приложение через Scripts/build_app.sh."
