#!/usr/bin/env python3
"""On-demand CUDA 12 / cuDNN 8 runtime installer for Windows."""

from __future__ import annotations

import ctypes
import hashlib
import os
import shutil
import subprocess
import sys
import tempfile
import time
import urllib.request
from pathlib import Path

ARCHIVE_URL = (
    "https://github.com/Purfview/whisper-standalone-win/releases/download/libs/"
    "cuBLAS.and.cuDNN_CUDA12_win_v1.7z"
)
ARCHIVE_SIZE = 469_128_837
ARCHIVE_SHA256 = "00e172183be7ec42f31cf00a41af60c26db8185acf7ca18291f507b72ea46017"
SEVEN_ZIP_SIZE = 600_064
SEVEN_ZIP_SHA256 = "e80db2dad715a6c5adabe292d31ed54e11f4e9b99ca349827b50573b175891bc"
CUDA_DRIVER_MINIMUM = (528, 33)

APP_ROOT = Path(__file__).resolve().parents[1]
RUNTIME_ROOT = APP_ROOT / "runtime" / "cuda12"
RUNTIME_BIN = RUNTIME_ROOT / "bin"
SEVEN_ZIP = APP_ROOT / "support" / "7zr.exe"

REQUIRED_DLL_HASHES = {
    "cublas64_12.dll": "e40202fe4223c1cd2d2dce7beec59e1ed61c7801bd827309183be9b50e358f4c",
    "cublasLt64_12.dll": "2a896460bef60ed57ef32b0875812f355a6984e671d638bb632f5e8c1d7a831f",
    "cudnn_cnn_infer64_8.dll": "faabb0b73b6c226cf23d04d43d2050144697c58b6bb86a49e38835e80b4b6387",
    "cudnn_ops_infer64_8.dll": "8b9635bc926e3a412a98c3155821b8d1da5b0b9f064835e8329d94d2869951dd",
}
_DLL_HANDLES: list[object] = []


def emit(message: str) -> None:
    print(message, flush=True)


def human_size(value: int) -> str:
    amount = float(value)
    for unit in ("Б", "КБ", "МБ", "ГБ"):
        if amount < 1024:
            return f"{amount:.1f} {unit}"
        amount /= 1024
    return f"{amount:.1f} ГБ"


def sha256_file(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as stream:
        for chunk in iter(lambda: stream.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def verify_file(path: Path, expected_size: int, expected_sha256: str, label: str) -> None:
    if not path.is_file():
        raise RuntimeError(f"{label}: файл не найден.")
    actual_size = path.stat().st_size
    if actual_size != expected_size:
        raise RuntimeError(
            f"{label}: неверный размер {actual_size} байт, ожидалось {expected_size}."
        )
    if sha256_file(path).lower() != expected_sha256.lower():
        raise RuntimeError(f"{label}: SHA-256 не совпадает.")


def nvidia_driver() -> tuple[str, tuple[int, int]] | None:
    windows_root = Path(os.environ.get("WINDIR", r"C:\Windows"))
    candidates = [
        "nvidia-smi",
        str(windows_root / "System32" / "nvidia-smi.exe"),
        r"C:\Program Files\NVIDIA Corporation\NVSMI\nvidia-smi.exe",
    ]
    for executable in candidates:
        try:
            result = subprocess.run(
                [executable, "--query-gpu=name,driver_version", "--format=csv,noheader"],
                capture_output=True,
                text=True,
                timeout=8,
                check=True,
            )
            first = result.stdout.strip().splitlines()[0]
            name, version = [part.strip() for part in first.split(",", 1)]
            parts = version.split(".")
            return name, (int(parts[0]), int(parts[1]) if len(parts) > 1 else 0)
        except (OSError, subprocess.SubprocessError, ValueError, IndexError):
            continue
    return None


def download_verified(
    url: str,
    destination: Path,
    expected_size: int,
    expected_sha256: str,
    label: str,
) -> None:
    if destination.is_file():
        try:
            verify_file(destination, expected_size, expected_sha256, label)
            return
        except RuntimeError:
            destination.unlink(missing_ok=True)

    partial = destination.with_suffix(destination.suffix + ".part")
    if partial.exists() and partial.stat().st_size >= expected_size:
        try:
            verify_file(partial, expected_size, expected_sha256, label)
            partial.replace(destination)
            return
        except RuntimeError:
            partial.unlink(missing_ok=True)

    offset = partial.stat().st_size if partial.exists() else 0
    headers = {"User-Agent": "kranval-audio/1.3.0"}
    if offset:
        headers["Range"] = f"bytes={offset}-"

    request = urllib.request.Request(url, headers=headers)
    emit(f"STATUS:Загружаю {label}…")
    with urllib.request.urlopen(request, timeout=90) as response:
        content_range = response.headers.get("Content-Range", "")
        if offset and response.status == 206 and content_range.startswith(f"bytes {offset}-"):
            mode = "ab"
        else:
            offset = 0
            mode = "wb"

        downloaded = offset
        last_report = 0.0
        with partial.open(mode) as output:
            while True:
                chunk = response.read(1024 * 1024)
                if not chunk:
                    break
                output.write(chunk)
                downloaded += len(chunk)
                now = time.monotonic()
                if now - last_report >= 0.4 or downloaded == expected_size:
                    last_report = now
                    fraction = min(0.999, downloaded / expected_size)
                    emit(
                        f"DOWNLOAD_PROGRESS:{fraction:.5f}:"
                        f"{human_size(downloaded)} / {human_size(expected_size)}"
                    )

    try:
        verify_file(partial, expected_size, expected_sha256, label)
    except Exception:
        partial.unlink(missing_ok=True)
        raise
    partial.replace(destination)


def validate_runtime(runtime_bin: Path) -> int:
    """Load runtime DLLs and verify that CTranslate2 can see the GPU."""
    if os.name != "nt":
        raise RuntimeError("Установка NVIDIA runtime поддерживается только в Windows.")

    missing = [name for name in REQUIRED_DLL_HASHES if not (runtime_bin / name).is_file()]
    if missing:
        raise RuntimeError("Не найдены библиотеки: " + ", ".join(missing))

    _DLL_HANDLES.append(os.add_dll_directory(str(runtime_bin)))
    import ctranslate2

    ctranslate2_dir = Path(ctranslate2.__file__).resolve().parent
    _DLL_HANDLES.append(os.add_dll_directory(str(ctranslate2_dir)))
    cudnn_base = ctranslate2_dir / "cudnn64_8.dll"
    if not cudnn_base.is_file():
        cudnn_base = runtime_bin / "cudnn64_8.dll"
    if not cudnn_base.is_file():
        raise RuntimeError("Не найдена базовая библиотека cudnn64_8.dll.")

    dll_paths = [
        runtime_bin / "cublas64_12.dll",
        runtime_bin / "cublasLt64_12.dll",
        cudnn_base,
        runtime_bin / "cudnn_ops_infer64_8.dll",
        runtime_bin / "cudnn_cnn_infer64_8.dll",
    ]
    for dll_path in dll_paths:
        try:
            _DLL_HANDLES.append(ctypes.WinDLL(str(dll_path)))
        except OSError as exc:
            raise RuntimeError(f"Не удалось загрузить {dll_path.name}: {exc}") from exc

    count = int(ctranslate2.get_cuda_device_count())
    if count < 1:
        raise RuntimeError("CTranslate2 не обнаружил совместимую NVIDIA GPU.")
    return count


def extract_archive(archive_path: Path, destination: Path) -> Path:
    verify_file(archive_path, ARCHIVE_SIZE, ARCHIVE_SHA256, "CUDA/cuDNN архив")
    verify_file(SEVEN_ZIP, SEVEN_ZIP_SIZE, SEVEN_ZIP_SHA256, "7-Zip 7zr.exe")

    test = subprocess.run(
        [str(SEVEN_ZIP), "t", "-y", str(archive_path)],
        capture_output=True,
        text=True,
        timeout=240,
    )
    if test.returncode != 0:
        details = (test.stderr or test.stdout)[-1200:]
        raise RuntimeError("Проверка 7z-архива не прошла: " + details)

    destination.mkdir(parents=True, exist_ok=True)
    extract = subprocess.run(
        [str(SEVEN_ZIP), "x", "-y", f"-o{destination}", str(archive_path)],
        capture_output=True,
        text=True,
        timeout=300,
    )
    if extract.returncode != 0:
        details = (extract.stderr or extract.stdout)[-1200:]
        raise RuntimeError("Не удалось распаковать CUDA runtime: " + details)

    extracted = {path.name.lower(): path for path in destination.rglob("*.dll")}
    for name, digest in REQUIRED_DLL_HASHES.items():
        path = extracted.get(name.lower())
        if path is None:
            raise RuntimeError(f"В архиве отсутствует обязательная библиотека {name}.")
        if sha256_file(path).lower() != digest.lower():
            raise RuntimeError(f"SHA-256 библиотеки {name} не совпадает.")
    return destination


def install() -> None:
    detected = nvidia_driver()
    if detected is None:
        raise RuntimeError("NVIDIA GPU не обнаружена. Проверь драйвер и nvidia-smi.")
    gpu_name, driver = detected
    if driver < CUDA_DRIVER_MINIMUM:
        raise RuntimeError(
            "Для CUDA 12 нужен драйвер NVIDIA 528.33 или новее. "
            f"Сейчас установлен {driver[0]}.{driver[1]}."
        )
    verify_file(SEVEN_ZIP, SEVEN_ZIP_SIZE, SEVEN_ZIP_SHA256, "7-Zip 7zr.exe")

    cache_dir = (
        Path(os.environ.get("LOCALAPPDATA", str(Path.home())))
        / "kranval-audio"
        / "downloads"
    )
    cache_dir.mkdir(parents=True, exist_ok=True)
    archive_path = cache_dir / "cuda12-cudnn8.7z"
    download_verified(
        ARCHIVE_URL,
        archive_path,
        ARCHIVE_SIZE,
        ARCHIVE_SHA256,
        "CUDA 12 / cuDNN 8",
    )

    emit("STATUS:Проверяю и распаковываю CUDA-библиотеки…")
    RUNTIME_ROOT.parent.mkdir(parents=True, exist_ok=True)
    staging_root = RUNTIME_ROOT.with_name("cuda12.new")
    backup_root = RUNTIME_ROOT.with_name("cuda12.old")
    if staging_root.exists():
        shutil.rmtree(staging_root, ignore_errors=True)
    if backup_root.exists():
        shutil.rmtree(backup_root, ignore_errors=True)

    with tempfile.TemporaryDirectory(prefix="kranval-cuda-") as temporary:
        temp_root = Path(temporary)
        extracted = extract_archive(archive_path, temp_root / "extracted")
        staged_bin = staging_root / "bin"
        staged_bin.mkdir(parents=True, exist_ok=True)
        for name in REQUIRED_DLL_HASHES:
            source = next(path for path in extracted.rglob("*.dll") if path.name.lower() == name.lower())
            shutil.copy2(source, staged_bin / name)

    notices = staging_root / "ThirdPartyNotices"
    notices.mkdir(parents=True, exist_ok=True)
    (notices / "RUNTIME-SOURCE.txt").write_text(
        "CUDA 12 / cuDNN 8.9.7 Windows runtime\n"
        f"Source: {ARCHIVE_URL}\n"
        f"Archive size: {ARCHIVE_SIZE}\n"
        f"Archive SHA-256: {ARCHIVE_SHA256}\n"
        "The archive is hosted by a third-party project, not by NVIDIA.\n"
        "The cuDNN inference DLLs are Authenticode-signed by NVIDIA; the cuBLAS DLLs "
        "in this tested asset are not Authenticode-signed.\n"
        "Review THIRD_PARTY_NOTICES.md and NVIDIA license terms before use.\n",
        encoding="utf-8",
    )

    count = validate_runtime(staged_bin)
    if RUNTIME_ROOT.exists():
        RUNTIME_ROOT.rename(backup_root)
    try:
        staging_root.rename(RUNTIME_ROOT)
    except Exception:
        if backup_root.exists() and not RUNTIME_ROOT.exists():
            backup_root.rename(RUNTIME_ROOT)
        raise
    if backup_root.exists():
        shutil.rmtree(backup_root, ignore_errors=True)

    emit(f"STATUS:CUDA готова. Обнаружено GPU: {count} ({gpu_name})")
    emit(f"DOWNLOAD_PROGRESS:1.0:{human_size(ARCHIVE_SIZE)} · проверка пройдена")


def check(runtime_dir: Path) -> None:
    count = validate_runtime(runtime_dir)
    emit(f"STATUS:CUDA runtime проверен. Обнаружено GPU: {count}")


def main() -> int:
    if len(sys.argv) not in (2, 3) or sys.argv[1] not in {"install", "check"}:
        emit("ERROR:Использование: gpu_runtime.py install | check [путь-к-CUDA-bin]")
        return 2
    try:
        if sys.argv[1] == "install":
            install()
        else:
            path = Path(sys.argv[2]).expanduser().resolve() if len(sys.argv) == 3 else RUNTIME_BIN
            check(path)
        return 0
    except Exception as exc:
        emit(f"ERROR:{exc}")
        return 1


if __name__ == "__main__":
    raise SystemExit(main())
