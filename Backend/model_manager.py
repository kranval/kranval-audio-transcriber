#!/usr/bin/env python3
"""kranval model cache inspector and downloader."""
import hashlib
import os
import re
import sys
import time
import urllib.request
from pathlib import Path

WHISPER_MODELS = {
    "whisper-base": "base",
    "whisper-small": "small",
    "whisper-medium": "medium",
    "whisper-large": "large-v3",
    "whisper-turbo": "large-v3-turbo",
}
QWEN_MODELS = {
    "qwen06": "Qwen/Qwen3-ASR-0.6B",
    "qwen17": "Qwen/Qwen3-ASR-1.7B",
}
# Pin immutable Hugging Face commits so an upstream change to main cannot
# silently change the weights used by an already published kranval version.
QWEN_REVISIONS = {
    "qwen06": "5eb144179a02acc5e5ba31e748d22b0cf3e303b0",
    "qwen17": "7278e1e70fe206f11671096ffdd38061171dd6e5",
}
ALLOW_PATTERNS = ["*.json", "*.safetensors", "*.txt", "*.model"]


def emit(message: str) -> None:
    print(message, flush=True)


def human_size(value: int) -> str:
    amount = float(value)
    for unit in ("Б", "КБ", "МБ", "ГБ", "ТБ"):
        if amount < 1024 or unit == "ТБ":
            return f"{amount:.1f} {unit}"
        amount /= 1024
    return f"{amount:.1f} ТБ"


def whisper_target(code: str):
    import whisper
    name = WHISPER_MODELS[code]
    url = whisper._MODELS[name]
    target = Path.home() / ".cache" / "whisper" / Path(url).name
    return url, target


def qwen_is_ready(repo_id: str, revision: str) -> tuple[bool, int]:
    from huggingface_hub import snapshot_download
    try:
        path = Path(snapshot_download(
            repo_id=repo_id,
            revision=revision,
            allow_patterns=ALLOW_PATTERNS,
            local_files_only=True,
        ))
        config_ok = (path / "config.json").is_file()
        tokenizer_ok = (path / "vocab.json").is_file() and (path / "merges.txt").is_file()
        weights = list(path.glob("*.safetensors"))
        ready = config_ok and tokenizer_ok and bool(weights) and all(
            f.stat().st_size > 1024 * 1024 for f in weights
        )
        size = sum(f.stat().st_size for f in path.rglob("*") if f.is_file())
        return ready, size
    except Exception:
        return False, 0


def status(code: str) -> None:
    if code in WHISPER_MODELS:
        url, target = whisper_target(code)
        size = target.stat().st_size if target.is_file() else 0
        ready = target.is_file() and size > 5 * 1024 * 1024
        emit(f"MODEL_STATUS:{code}:{1 if ready else 0}:{size}")
        return
    if code in QWEN_MODELS:
        ready, size = qwen_is_ready(QWEN_MODELS[code], QWEN_REVISIONS[code])
        emit(f"MODEL_STATUS:{code}:{1 if ready else 0}:{size}")
        return
    emit(f"ERROR:Неизвестная модель: {code}")
    raise SystemExit(2)


def sha256_file(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as file:
        for chunk in iter(lambda: file.read(4 * 1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def download_whisper(code: str) -> None:
    url, target = whisper_target(code)
    expected_hash = url.rstrip("/").split("/")[-2]
    target.parent.mkdir(parents=True, exist_ok=True)

    if target.is_file() and sha256_file(target) == expected_hash:
        emit("DOWNLOAD_PROGRESS:1.0:Модель уже находится на диске")
        return

    part = target.with_suffix(target.suffix + ".part")
    if target.exists() and not part.exists():
        target.replace(part)

    offset = part.stat().st_size if part.exists() else 0
    headers = {"User-Agent": "kranval/1.0"}
    if offset:
        headers["Range"] = f"bytes={offset}-"

    emit(f"STATUS:Загружаю Whisper {WHISPER_MODELS[code]}…")
    request = urllib.request.Request(url, headers=headers)

    try:
        with urllib.request.urlopen(request, timeout=60) as response:
            content_range = response.headers.get("Content-Range", "")
            if response.status == 206 and content_range:
                match = re.search(r"/(\d+)$", content_range)
                total = int(match.group(1)) if match else offset + int(response.headers.get("Content-Length", 0))
                mode = "ab"
            else:
                offset = 0
                total = int(response.headers.get("Content-Length", 0))
                mode = "wb"

            downloaded = offset
            last_emit = 0.0
            emit(f"DOWNLOAD_PROGRESS:{downloaded / total if total else 0:.5f}:{human_size(downloaded)} / {human_size(total) if total else 'определяется'}")

            with part.open(mode) as output:
                while True:
                    chunk = response.read(1024 * 1024)
                    if not chunk:
                        break
                    output.write(chunk)
                    downloaded += len(chunk)
                    now = time.monotonic()
                    if now - last_emit >= 0.35:
                        last_emit = now
                        fraction = min(0.999, downloaded / total) if total else 0
                        emit(f"DOWNLOAD_PROGRESS:{fraction:.5f}:{human_size(downloaded)} / {human_size(total) if total else 'загружено'}")

        emit("STATUS:Проверяю контрольную сумму модели…")
        actual_hash = sha256_file(part)
        if actual_hash != expected_hash:
            raise RuntimeError("Контрольная сумма не совпала. Файл модели повреждён; повтори загрузку.")
        part.replace(target)
        emit(f"DOWNLOAD_PROGRESS:1.0:{human_size(target.stat().st_size)} · проверка пройдена")
    except Exception:
        # Keep the partial file so the next attempt can resume the download.
        raise


def download_qwen(code: str) -> None:
    from huggingface_hub import snapshot_download
    from tqdm.auto import tqdm as Tqdm
    import io
    import threading

    repo_id = QWEN_MODELS[code]
    revision = QWEN_REVISIONS[code]
    os.environ["HF_HUB_DISABLE_PROGRESS_BARS"] = "0"

    class ReportingTqdm(Tqdm):
        def __init__(self, *args, **kwargs):
            group_name = str(kwargs.pop("name", ""))
            description = str(kwargs.get("desc", ""))
            self._report_bytes = (
                "transfer" in group_name.lower()
                or "reconstruct" in group_name.lower()
                or "downloading bytes" in description.lower()
            )
            self._last_report = 0.0
            kwargs.setdefault("file", io.StringIO())
            kwargs.setdefault("leave", False)
            if kwargs.get("disable") is None:
                kwargs["disable"] = False
            super().__init__(*args, **kwargs)

        def update(self, n=1):
            result = super().update(n)
            if self._report_bytes and self.total and self.total > 1024 * 1024:
                now = time.monotonic()
                if now - self._last_report >= 0.3 or self.n >= self.total:
                    self._last_report = now
                    fraction = min(0.999, max(0.0, self.n / self.total))
                    detail = f"{human_size(int(self.n))} / {human_size(int(self.total))}"
                    emit(f"DOWNLOAD_PROGRESS:{fraction:.5f}:{detail}")
            return result

    emit(f"STATUS:Подключаюсь к хранилищу модели {repo_id}…")
    import huggingface_hub._snapshot_download as snapshot_module
    snapshot_module.hf_tqdm = ReportingTqdm

    emit("STATUS:Загружаю файлы модели Qwen…")
    snapshot_download(
        repo_id=repo_id,
        revision=revision,
        allow_patterns=ALLOW_PATTERNS,
        max_workers=1,
        tqdm_class=ReportingTqdm,
    )

    ready, size = qwen_is_ready(repo_id, revision)
    if not ready:
        raise RuntimeError("Загрузка завершилась, но модель не прошла проверку локального кеша.")
    emit(f"DOWNLOAD_PROGRESS:1.0:{human_size(size)} · модель проверена")


def main():
    if len(sys.argv) == 2 and sys.argv[1] == "status-all":
        for model_code in (*WHISPER_MODELS.keys(), *QWEN_MODELS.keys()):
            status(model_code)
        return

    if len(sys.argv) != 3:
        emit("ERROR:Использование: model_manager.py status-all|status|download model")
        raise SystemExit(2)

    action, code = sys.argv[1:3]
    if action == "status":
        status(code)
    elif action == "download":
        if code in WHISPER_MODELS:
            download_whisper(code)
        elif code in QWEN_MODELS:
            download_qwen(code)
        else:
            emit(f"ERROR:Неизвестная модель: {code}")
            raise SystemExit(2)
        emit("STATUS:Модель успешно загружена и готова к работе")
    else:
        emit(f"ERROR:Неизвестная операция: {action}")
        raise SystemExit(2)


if __name__ == "__main__":
    try:
        main()
    except Exception as exc:
        emit(f"ERROR:{exc}")
        raise SystemExit(1)
