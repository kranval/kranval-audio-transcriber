#!/usr/bin/env python3
"""On-demand CUDA 12 / cuDNN 8 runtime installer for Windows."""

from __future__ import annotations

import os
import shutil
import sys
import tempfile
import urllib.request
from pathlib import Path

ARCHIVE_URL = (
    "https://github.com/Purfview/whisper-standalone-win/releases/download/libs/"
    "cuBLAS.and.cuDNN_CUDA12_win_v1.7z"
)
ARCHIVE_SIZE = 469_128_837
APP_ROOT = Path(__file__).resolve().parents[1]
RUNTIME_ROOT = APP_ROOT / "runtime" / "cuda12"
RUNTIME_BIN = RUNTIME_ROOT / "bin"


def emit(message: str) -> None:
    print(message, flush=True)


def human_size(value: int) -> str:
    amount = float(value)
    for unit in ("Б", "КБ", "МБ", "ГБ"):
        if amount < 1024:
            return f"{amount:.1f} {unit}"
        amount /= 1024
    return f"{amount:.1f} ГБ"


def download_archive(destination: Path) -> None:
    partial = destination.with_suffix(".7z.part")
    offset = partial.stat().st_size if partial.exists() else 0
    headers = {"User-Agent": "kranval-audio/1.3.0"}
    if offset:
        headers["Range"] = f"bytes={offset}-"

    request = urllib.request.Request(ARCHIVE_URL, headers=headers)
    emit("STATUS:Загружаю CUDA 12 и cuDNN 8…")
    with urllib.request.urlopen(request, timeout=60) as response:
        if response.status == 206 and offset:
            mode = "ab"
        else:
            offset = 0
            mode = "wb"

        downloaded = offset
        total = ARCHIVE_SIZE
        last_report = 0.0
        import time

        with partial.open(mode) as output:
            while True:
                chunk = response.read(1024 * 1024)
                if not chunk:
                    break
                output.write(chunk)
                downloaded += len(chunk)
                now = time.monotonic()
                if now - last_report >= 0.35 or downloaded == total:
                    last_report = now
                    fraction = min(0.999, downloaded / total)
                    emit(
                        f"DOWNLOAD_PROGRESS:{fraction:.5f}:"
                        f"{human_size(downloaded)} / {human_size(total)}"
                    )

    if partial.stat().st_size != ARCHIVE_SIZE:
        raise RuntimeError(
            f"Размер CUDA-архива не совпадает: {partial.stat().st_size} "
            f"вместо {ARCHIVE_SIZE} байт. Повтори загрузку."
        )
    partial.replace(destination)


def install() -> None:
    try:
        import py7zr
    except ImportError as exc:
        raise RuntimeError("В установке отсутствует модуль py7zr.") from exc

    detected = False
    for executable in (
        "nvidia-smi",
        r"C:\Program Files\NVIDIA Corporation\NVSMI\nvidia-smi.exe",
    ):
        try:
            import subprocess

            subprocess.run(
                [executable, "-L"],
                capture_output=True,
                timeout=5,
                check=True,
            )
            detected = True
            break
        except (OSError, subprocess.SubprocessError):
            continue
    if not detected:
        raise RuntimeError("NVIDIA GPU или nvidia-smi не обнаружены.")

    cache_dir = Path(os.environ.get("LOCALAPPDATA", str(Path.home()))) / "kranval-audio" / "downloads"
    cache_dir.mkdir(parents=True, exist_ok=True)
    archive_path = cache_dir / "cuda12-cudnn8.7z"
    if not archive_path.is_file() or archive_path.stat().st_size != ARCHIVE_SIZE:
        download_archive(archive_path)

    emit("STATUS:Распаковываю CUDA-библиотеки…")
    with tempfile.TemporaryDirectory(prefix="kranval-cuda-") as temporary:
        temp_root = Path(temporary)
        extracted = temp_root / "extracted"
        bin_dir = temp_root / "bin"
        notices = temp_root / "ThirdPartyNotices"
        extracted.mkdir()
        bin_dir.mkdir()
        notices.mkdir()

        with py7zr.SevenZipFile(archive_path, mode="r") as archive:
            archive.extractall(path=extracted)

        dll_files = list(extracted.rglob("*.dll"))
        if not dll_files:
            raise RuntimeError("В CUDA-архиве не найдены DLL.")

        copied: set[str] = set()
        for source in dll_files:
            name = source.name.lower()
            target = bin_dir / source.name
            if name in copied:
                existing = target
                if existing.exists() and existing.stat().st_size >= source.stat().st_size:
                    continue
            shutil.copy2(source, target)
            copied.add(name)

        required = ("cublas64_12.dll", "cudnn64_8.dll")
        missing = [name for name in required if not (bin_dir / name).is_file()]
        if missing:
            raise RuntimeError(
                "CUDA-архив не содержит обязательные библиотеки: " + ", ".join(missing)
            )

        text_files = [
            item for item in extracted.rglob("*")
            if item.is_file()
            and (
                item.suffix.lower() in {".txt", ".md"}
                or item.name.lower().startswith(("license", "notice", "copying"))
            )
        ]
        for index, source in enumerate(text_files):
            target = notices / f"{index:02d}-{source.name}"
            shutil.copy2(source, target)

        marker = notices / "RUNTIME-SOURCE.txt"
        marker.write_text(
            "CUDA 12 / cuDNN 8 Windows runtime archive\n"
            "Source: Purfview/whisper-standalone-win, GitHub release asset "
            "cuBLAS.and.cuDNN_CUDA12_win_v1.7z\n"
            "Intended for CTranslate2 4.4.x.\n",
            encoding="utf-8",
        )

        staging = RUNTIME_ROOT.with_name("cuda12.new")
        if staging.exists():
            shutil.rmtree(staging, ignore_errors=True)
        staging.mkdir(parents=True)
        shutil.copytree(bin_dir, staging / "bin")
        shutil.copytree(notices, staging / "ThirdPartyNotices")

        if RUNTIME_ROOT.exists():
            backup = RUNTIME_ROOT.with_name("cuda12.old")
            if backup.exists():
                shutil.rmtree(backup, ignore_errors=True)
            RUNTIME_ROOT.rename(backup)
            try:
                staging.rename(RUNTIME_ROOT)
            except Exception:
                backup.rename(RUNTIME_ROOT)
                raise
            shutil.rmtree(backup, ignore_errors=True)
        else:
            staging.rename(RUNTIME_ROOT)

    emit("STATUS:NVIDIA runtime установлен. Проверяю доступность GPU…")
    os.environ["PATH"] = str(RUNTIME_BIN) + os.pathsep + os.environ.get("PATH", "")
    try:
        dll_directory = os.add_dll_directory(str(RUNTIME_BIN))
        import ctranslate2

        count = ctranslate2.get_cuda_device_count()
    except Exception as exc:
        raise RuntimeError(
            "CUDA-библиотеки установлены, но CTranslate2 не смог инициализировать GPU. "
            f"Проверь драйвер NVIDIA: {exc}"
        ) from exc
    if count < 1:
        raise RuntimeError(
            "CUDA runtime установлен, но совместимая GPU не обнаружена. "
            "Проверь драйвер NVIDIA (для CUDA 12 требуется 528.33 или новее)."
        )
    emit(f"STATUS:CUDA доступна. Обнаружено GPU: {count}")
    emit(f"DOWNLOAD_PROGRESS:1.0:{human_size(ARCHIVE_SIZE)} · проверка пройдена")


def main() -> int:
    if len(sys.argv) != 2 or sys.argv[1] != "install":
        emit("ERROR:Использование: gpu_runtime.py install")
        return 2
    try:
        install()
        return 0
    except Exception as exc:
        emit(f"ERROR:{exc}")
        return 1


if __name__ == "__main__":
    raise SystemExit(main())
