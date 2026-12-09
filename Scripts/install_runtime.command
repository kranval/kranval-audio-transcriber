#!/bin/zsh
set -euo pipefail
BUILD_TEMP=""

finish() {
  local exit_code=$?
  trap - EXIT
  if [[ -n "$BUILD_TEMP" && -d "$BUILD_TEMP" ]]; then
    rm -rf "$BUILD_TEMP"
  fi
  if (( exit_code == 0 )); then
    echo
    echo "Установка зависимостей kranval завершена."
  else
    echo
    echo "Установка завершилась с ошибкой (код $exit_code)."
    echo "Проверь сообщения выше и повтори запуск после устранения причины."
  fi
  echo
  read -r "?Нажми Enter, чтобы закрыть это окно..."
  exit "$exit_code"
}
trap finish EXIT

fail() {
  echo "Ошибка: $*"
  exit 1
}

ROOT="$(cd "$(dirname "$0")" && pwd)"
APP="$ROOT/kranval.app"
if [[ ! -d "$APP" ]]; then
  APP="/Applications/kranval.app"
fi
[[ -d "$APP" ]] || fail "Не найден kranval.app. Сначала перетащи приложение в папку Applications."
SUPPORT_RESOURCES="$APP/Contents/Resources/kranval-support"
REQUIREMENTS="$SUPPORT_RESOURCES/requirements.txt"
WHISPER_BUILDER="$SUPPORT_RESOURCES/build_whisper_wheel.sh"
[[ -f "$REQUIREMENTS" ]] || fail "В приложении отсутствует requirements.txt."
[[ -x "$WHISPER_BUILDER" ]] || fail "В приложении отсутствует сборщик Whisper."

[[ "$(uname -m)" == "arm64" ]] || fail "Эта версия предназначена для Apple Silicon (M1 и новее)."
MACOS_MAJOR="$(sw_vers -productVersion | cut -d. -f1)"
(( MACOS_MAJOR >= 14 )) || fail "Требуется macOS 14 или новее."

if ! command -v brew >/dev/null 2>&1; then
  echo "Homebrew не найден."
  echo "Установи Homebrew с https://brew.sh/, затем запусти этот файл ещё раз."
  exit 1
fi

echo "Проверяю Python 3.12…"
if ! brew list --versions python@3.12 >/dev/null 2>&1; then
  brew install python@3.12
fi
PYTHON="$(brew --prefix python@3.12)/bin/python3.12"
[[ -x "$PYTHON" ]] || fail "Не найден Python 3.12 после установки Homebrew."

echo
echo "Проверяю FFmpeg…"
if ! command -v ffmpeg >/dev/null 2>&1; then
  brew install ffmpeg
fi
command -v ffmpeg >/dev/null 2>&1 || fail "FFmpeg не найден после установки."

SUPPORT="$HOME/Library/Application Support/kranval"
VENV="$SUPPORT/venv"
mkdir -p "$SUPPORT"
if [[ ! -x "$VENV/bin/python" ]]; then
  "$PYTHON" -m venv "$VENV"
fi

echo
echo "Подготавливаю сборку Whisper…"
BUILD_TEMP="$(mktemp -d "$TMPDIR/kranval-runtime-install.XXXXXX")"
"$WHISPER_BUILDER" "$PYTHON" "$BUILD_TEMP/wheels"

echo
echo "Устанавливаю Python-зависимости kranval…"
"$VENV/bin/python" -m pip install --upgrade pip "setuptools==84.2.1" wheel
"$VENV/bin/python" -m pip install --no-build-isolation --find-links "$BUILD_TEMP/wheels" --requirement "$REQUIREMENTS"

echo
echo "Проверяю установленные движки…"
"$VENV/bin/python" - <<'PY'
import whisper
import mlx_qwen3_asr
import huggingface_hub
print("Whisper:", whisper.__file__)
print("Qwen3-ASR:", mlx_qwen3_asr.__file__)
print("Hugging Face Hub:", huggingface_hub.__version__)
PY
ffmpeg -version | head -n 1

echo
echo "Среда создана: $VENV"
echo "Теперь можно запустить kranval из папки Applications."
