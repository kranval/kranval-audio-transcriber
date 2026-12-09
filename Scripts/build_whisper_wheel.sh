#!/bin/zsh
set -euo pipefail

if (( $# < 2 )); then
  echo "Usage: build_whisper_wheel.sh <python3.12> <wheel-output-directory>"
  exit 2
fi
PYTHON="$1"
WHEEL_DIR="$2"
[[ -x "$PYTHON" ]] || { echo "Python 3.12 executable not supplied."; exit 2; }

TMP="$(mktemp -d "$TMPDIR/kranval-whisper-build.XXXXXX")"
trap 'rm -rf "$TMP"' EXIT
mkdir -p "$WHEEL_DIR" "$TMP/shim"

BUILD_VENV="$TMP/build-venv"
"$PYTHON" -m venv "$BUILD_VENV"
"$BUILD_VENV/bin/python" -m pip install --upgrade pip "setuptools==84.2.1" wheel

# Whisper 20240930's setup.py imports only pkg_resources.parse_requirements.
# pkg_resources was removed from setuptools 82. This build-only shim keeps
# its requirements parsing behavior without installing the vulnerable legacy
# setuptools release; no shim is included in kranval or its runtime.
cat > "$TMP/shim/pkg_resources.py" <<'PY'
"""Minimal build-time compatibility for Whisper 20240930 setup.py."""

class _RequirementLine:
    def __init__(self, value: str):
        self.value = value

    def __str__(self) -> str:
        return self.value


def parse_requirements(source):
    for raw in source:
        value = raw.strip()
        if value and not value.startswith("#"):
            yield _RequirementLine(value)
PY

PYTHONPATH="$TMP/shim${PYTHONPATH:+:$PYTHONPATH}" \
  "$BUILD_VENV/bin/python" -m pip wheel \
    --no-cache-dir \
    --no-build-isolation \
    --no-deps \
    --wheel-dir "$WHEEL_DIR" \
    "openai-whisper==20240930"

WHEEL="$WHEEL_DIR/openai_whisper-20240930-py3-none-any.whl"
[[ -s "$WHEEL" ]] || { echo "Whisper wheel was not created."; exit 1; }
echo "Built Whisper wheel with setuptools 84.2.1: $WHEEL"
