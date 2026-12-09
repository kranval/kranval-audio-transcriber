#!/bin/zsh
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
SUPPORT="$HOME/Library/Application Support/kranval"
LEGACY_SUPPORT="$HOME/Library/Application Support/AudioText"
VENV_PY="$SUPPORT/venv/bin/python"
if [[ ! -x "$VENV_PY" && -x "$LEGACY_SUPPORT/venv/bin/python" ]]; then
  VENV_PY="$LEGACY_SUPPORT/venv/bin/python"
fi
SYSTEM_PY="/usr/bin/python3"
MODEL_MANAGER="$SCRIPT_DIR/model_manager.py"
if [[ ! -f "$MODEL_MANAGER" ]]; then MODEL_MANAGER="$SCRIPT_DIR/../Backend/model_manager.py"; fi
ACTION="${1:-}"
MODEL="${2:-}"

run_status() {
  local model="$1"
  case "$model" in
    qwen06|qwen17)
      if [[ ! -x "$VENV_PY" ]]; then
        echo "ERROR:Среда Qwen не установлена"
        return 2
      fi
      "$VENV_PY" "$MODEL_MANAGER" status "$model"
      ;;
    whisper-base|whisper-medium|whisper-large|whisper-turbo)
      if [[ -x "$VENV_PY" ]] && "$VENV_PY" -c 'import whisper' >/dev/null 2>&1; then
        "$VENV_PY" "$MODEL_MANAGER" status "$model"
      else
        "$SYSTEM_PY" "$MODEL_MANAGER" status "$model"
      fi
      ;;
    *)
      echo "ERROR:Неизвестная модель: $model"
      return 2
      ;;
  esac
}

if [[ "$ACTION" == "status-all" ]]; then
  for model in whisper-base whisper-medium whisper-large whisper-turbo qwen06 qwen17; do
    run_status "$model" || true
  done
  exit 0
fi

if [[ "$ACTION" != "download" || -z "$MODEL" ]]; then
  echo "ERROR:Неизвестная операция или не указана модель"
  exit 2
fi

case "$MODEL" in
  qwen06|qwen17)
    if [[ ! -x "$VENV_PY" ]]; then
      echo "ERROR:Среда Qwen не установлена"
      exit 2
    fi
    exec "$VENV_PY" "$MODEL_MANAGER" download "$MODEL"
    ;;
  whisper-base|whisper-medium|whisper-large|whisper-turbo)
    if [[ -x "$VENV_PY" ]] && "$VENV_PY" -c 'import whisper' >/dev/null 2>&1; then
      exec "$VENV_PY" "$MODEL_MANAGER" download "$MODEL"
    fi
    exec "$SYSTEM_PY" "$MODEL_MANAGER" download "$MODEL"
    ;;
  *)
    echo "ERROR:Неизвестная модель: $MODEL"
    exit 2
    ;;
esac
