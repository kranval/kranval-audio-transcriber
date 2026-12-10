#!/bin/zsh
set -euo pipefail

PYTHON_ROOT="${1:?Usage: prune_embedded_python.sh <Python root>}"
SITE_PACKAGES="$PYTHON_ROOT/site-packages"
BASE_SITE="$PYTHON_ROOT/lib/python3.12/site-packages"
[[ -d "$SITE_PACKAGES" ]] || { echo "Embedded site-packages folder not found."; exit 2; }

# The GUI app launches only python3.12 directly. Remove pip/idle/pydoc/config
# command wrappers so strict app-bundle signature verification sees no
# unbundled script entry points.
find "$PYTHON_ROOT/bin" -mindepth 1 -maxdepth 1 ! -name python3.12 -exec rm -rf {} +

# Development-only CPython headers, Tk UI modules, and package build tools are
# not needed by kranval audio at runtime. Third-party license metadata is kept.
rm -rf \
  "$PYTHON_ROOT/include" \
  "$PYTHON_ROOT/lib/pkgconfig" \
  "$PYTHON_ROOT/lib/tcl9.0" \
  "$PYTHON_ROOT/lib/tk9.0" \
  "$PYTHON_ROOT/lib/python3.12/tkinter" \
  "$PYTHON_ROOT/lib/python3.12/idlelib" \
  "$PYTHON_ROOT/lib/python3.12/turtledemo" \
  "$PYTHON_ROOT/lib/python3.12/test" \
  "$PYTHON_ROOT/lib/python3.12/tests" \
  "$BASE_SITE/pip" \
  "$BASE_SITE/setuptools" \
  "$BASE_SITE/wheel" \
  "$SITE_PACKAGES/pip" \
  "$SITE_PACKAGES/setuptools" \
  "$SITE_PACKAGES/wheel" \
  "$SITE_PACKAGES/torch/include" \
  "$SITE_PACKAGES/mlx/include"

find "$PYTHON_ROOT" -type d -name __pycache__ -prune -exec rm -rf {} +

PYTHONPATH="$SITE_PACKAGES" "$PYTHON_ROOT/bin/python3.12" - <<'PY'
import sys
import mlx.core as mx
import mlx_qwen3_asr
import torch
import whisper
import huggingface_hub
print("Trimmed embedded runtime smoke test passed:", sys.version.split()[0])
PY
