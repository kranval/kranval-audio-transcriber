#!/bin/zsh
set -euo pipefail

INPUT="$1"
ENGINE="$2"
LANG="$3"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
SUPPORT="$HOME/Library/Application Support/kranval"
LEGACY_SUPPORT="$HOME/Library/Application Support/AudioText"
VENV_PY="$SUPPORT/venv/bin/python"
if [[ ! -x "$VENV_PY" && -x "$LEGACY_SUPPORT/venv/bin/python" ]]; then
  VENV_PY="$LEGACY_SUPPORT/venv/bin/python"
fi
SYSTEM_PY="/usr/bin/python3"
BACKEND="$SCRIPT_DIR/backend.py"
if [[ ! -f "$BACKEND" ]]; then BACKEND="$SCRIPT_DIR/../Backend/backend.py"; fi
export PATH="/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:$PATH"

if [[ "$ENGINE" == qwen* ]]; then
  if [[ ! -x "$VENV_PY" ]]; then
    echo 'STATUS:Среда Qwen не установлена. Запусти Scripts/bootstrap_dev.sh.'
    exit 2
  fi
  exec "$VENV_PY" "$BACKEND" "$INPUT" "$ENGINE" "$LANG"
fi

if [[ -x "$VENV_PY" ]] && "$VENV_PY" -c 'import whisper' >/dev/null 2>&1; then
  exec "$VENV_PY" "$BACKEND" "$INPUT" "$ENGINE" "$LANG"
fi

# Compatibility fallback for the original local installation.
exec "$SYSTEM_PY" "$BACKEND" "$INPUT" "$ENGINE" "$LANG"
