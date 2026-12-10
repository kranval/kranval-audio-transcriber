#!/usr/bin/env python3
"""Download and inspect pinned CTranslate2 Whisper models."""

from __future__ import annotations

import io
import os
import sys
import time
from pathlib import Path

MODELS = {
    "whisper-base": ("Systran/faster-whisper-base", "ebe41f70d5b6dfa9166e2c581c45c9c0cfc57b66", "Base"),
    "whisper-small": ("Systran/faster-whisper-small", "536b0662742c02347bc0e980a01041f333bce120", "Small"),
    "whisper-medium": ("Systran/faster-whisper-medium", "08e178d48790749d25932bbc082711ddcfdfbc4f", "Medium"),
    "whisper-large": ("Systran/faster-whisper-large-v3", "edaa852ec7e145841d8ffdb056a99866b5f0a478", "Large-v3"),
    "whisper-turbo": ("mobiuslabsgmbh/faster-whisper-large-v3-turbo", "0a363e9161cbc7ed1431c9597a8ceaf0c4f78fcf", "Large-v3 Turbo"),
}
ALLOW_PATTERNS = [
    "config.json",
    "model.bin",
    "preprocessor_config.json",
    "tokenizer.json",
    "vocabulary.json",
    "vocabulary.txt",
]


def emit(message: str) -> None:
    print(message, flush=True)


def human_size(value: int) -> str:
    amount = float(value)
    for unit in ("Б", "КБ", "МБ", "ГБ", "ТБ"):
        if amount < 1024 or unit == "ТБ":
            return f"{amount:.1f} {unit}"
        amount /= 1024
    return f"{amount:.1f} ТБ"


def local_snapshot(repo_id: str, revision: str) -> Path | None:
    from huggingface_hub import snapshot_download

    try:
        return Path(
            snapshot_download(
                repo_id=repo_id,
                revision=revision,
                allow_patterns=ALLOW_PATTERNS,
                local_files_only=True,
            )
        )
    except Exception:
        return None


def snapshot_size(path: Path) -> int:
    return sum(file.stat().st_size for file in path.rglob("*") if file.is_file())


def is_valid_model(path: Path) -> bool:
    required = ("config.json", "model.bin", "tokenizer.json")
    return (
        all((path / name).is_file() for name in required)
        and (path / "model.bin").stat().st_size > 5 * 1024 * 1024
    )


def status(code: str) -> None:
    if code not in MODELS:
        emit(f"ERROR:Неизвестная модель: {code}")
        raise SystemExit(2)

    repo_id, revision, _label = MODELS[code]
    path = local_snapshot(repo_id, revision)
    ready = bool(path and is_valid_model(path))
    size = snapshot_size(path) if path and ready else 0
    emit(f"MODEL_STATUS:{code}:{1 if ready else 0}:{size}")


def download_model(code: str) -> None:
    if code not in MODELS:
        emit(f"ERROR:Неизвестная модель: {code}")
        raise SystemExit(2)

    from huggingface_hub import snapshot_download
    import huggingface_hub._snapshot_download as snapshot_module
    from tqdm.auto import tqdm as Tqdm

    repo_id, revision, label = MODELS[code]
    os.environ["HF_HUB_DISABLE_PROGRESS_BARS"] = "0"

    class ReportingTqdm(Tqdm):
        def __init__(self, *args, **kwargs):
            self._report = (
                str(kwargs.get("desc", "")).lower().find("downloading") >= 0
                or str(kwargs.get("unit", "")).lower() in {"b", "byte", "bytes"}
            )
            self._last_report = 0.0
            kwargs.setdefault("file", io.StringIO())
            kwargs.setdefault("leave", False)
            if kwargs.get("disable") is None:
                kwargs["disable"] = False
            super().__init__(*args, **kwargs)

        def update(self, n=1):
            result = super().update(n)
            if self._report and self.total and self.total > 1024 * 1024:
                now = time.monotonic()
                if now - self._last_report >= 0.35 or self.n >= self.total:
                    self._last_report = now
                    fraction = min(0.999, max(0.0, self.n / self.total))
                    detail = f"{human_size(int(self.n))} / {human_size(int(self.total))}"
                    emit(f"DOWNLOAD_PROGRESS:{fraction:.5f}:{detail}")
            return result

    snapshot_module.hf_tqdm = ReportingTqdm
    emit(f"STATUS:Загружаю Faster-Whisper {label}…")
    path = Path(
        snapshot_download(
            repo_id=repo_id,
            revision=revision,
            allow_patterns=ALLOW_PATTERNS,
            max_workers=2,
            tqdm_class=ReportingTqdm,
        )
    )
    if not is_valid_model(path):
        raise RuntimeError("Загруженная модель не прошла проверку файлов.")
    size = snapshot_size(path)
    emit(f"DOWNLOAD_PROGRESS:1.0:{human_size(size)} · модель проверена")


def main() -> int:
    if len(sys.argv) == 2 and sys.argv[1] == "status-all":
        for code in MODELS:
            status(code)
        return 0

    if len(sys.argv) != 3:
        emit("ERROR:Использование: model_manager.py status-all|download <model>")
        return 2

    action, code = sys.argv[1:3]
    try:
        if action == "download":
            download_model(code)
        elif action == "status":
            status(code)
        else:
            emit(f"ERROR:Неизвестная операция: {action}")
            return 2
    except Exception as exc:
        emit(f"ERROR:{exc}")
        return 1

    emit("STATUS:Модель готова к работе")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
