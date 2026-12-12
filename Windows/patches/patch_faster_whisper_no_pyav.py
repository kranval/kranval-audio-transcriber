#!/usr/bin/env python3
"""Make Faster-Whisper's PyAV path decoder optional for the FFmpeg-backed app."""
from __future__ import annotations

import argparse
from pathlib import Path

OLD_IMPORT = "import av\nimport numpy as np"
NEW_IMPORT = 'try:\n    import av\nexcept ImportError:  # FFmpeg decodes audio before calling WhisperModel.\n    av = None\nimport numpy as np'
DECODER_LINE = "    resampler = av.audio.resampler.AudioResampler("
GUARD = '    if av is None:\n        raise RuntimeError(\n            "Path decoding requires optional PyAV; pass a NumPy waveform decoded by FFmpeg."\n        )\n'


def patch_file(path: Path) -> bool:
    text = path.read_text(encoding="utf-8")
    changed = False
    if NEW_IMPORT not in text:
        if text.count(OLD_IMPORT) != 1:
            raise RuntimeError(f"Expected one Faster-Whisper PyAV import block in {path}.")
        text = text.replace(OLD_IMPORT, NEW_IMPORT, 1)
        changed = True
    if GUARD.strip() not in text:
        if text.count(DECODER_LINE) != 1:
            raise RuntimeError(f"Expected one Faster-Whisper PyAV decoder call in {path}.")
        text = text.replace(DECODER_LINE, GUARD + DECODER_LINE, 1)
        changed = True
    path.write_text(text, encoding="utf-8", newline="\n")
    return changed


def patch(site_packages: Path) -> bool:
    path = site_packages / "faster_whisper" / "audio.py"
    if not path.is_file():
        raise FileNotFoundError(f"Faster-Whisper audio module was not installed at {path}")
    changed = patch_file(path)
    text = path.read_text(encoding="utf-8")
    if "except ImportError" not in text or "if av is None:" not in text:
        raise RuntimeError("Faster-Whisper no-PyAV patch verification failed.")
    return changed


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("site_packages", type=Path)
    args = parser.parse_args()
    changed = patch(args.site_packages)
    print("FASTER_WHISPER_NO_PYAV_PATCH_APPLIED" if changed else "FASTER_WHISPER_NO_PYAV_PATCH_ALREADY_APPLIED")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
