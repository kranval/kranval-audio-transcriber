#!/usr/bin/env python3
"""On-demand NVIDIA CUDA 12 / cuDNN 8 runtime installer for Windows."""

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
import zipfile
from pathlib import Path, PurePosixPath

APP_ROOT = Path(__file__).resolve().parents[1]
RUNTIME_ROOT = APP_ROOT / "runtime" / "cuda12"
RUNTIME_BIN = RUNTIME_ROOT / "bin"
DOWNLOAD_ROOT = Path(os.environ.get("LOCALAPPDATA", str(Path.home()))) / "kranval-audio" / "downloads"
CUDA_DRIVER_MINIMUM = (528, 33)

# NVIDIA-published wheels from PyPI. The application downloads these directly
# to the user's PC; the proprietary DLLs are not included in the base installer.
WHEELS = (
    {
        "name": "cuBLAS 12.4.5.8",
        "file": "nvidia_cublas_cu12-12.4.5.8-py3-none-win_amd64.whl",
        "url": "https://files.pythonhosted.org/packages/e2/2a/4f27ca96232e8b5269074a72e03b4e0d43aa68c9b965058b1684d07c6ff8/nvidia_cublas_cu12-12.4.5.8-py3-none-win_amd64.whl",
        "size": 396_895_858,
        "sha": "5a796786da89203a0657eda402bcdcec6180254a8ac22d72213abc42069522dc",
        "prefix": "nvidia/cublas/bin/",
    },
    {
        "name": "cuDNN 8.9.7.29",
        "file": "nvidia_cudnn_cu12-8.9.7.29-py3-none-win_amd64.whl",
        "url": "https://files.pythonhosted.org/packages/25/87/b378ca9ac1f91ff68dadf517f9f804a5992315dfa5001efc46fc5966fa4d/nvidia_cudnn_cu12-8.9.7.29-py3-none-win_amd64.whl",
        "size": 719_350_766,
        "sha": "4447321a2bdc8bd965084c1824575eb04f47a03ab62bbeb6cce7e9f74c3657f3",
        "prefix": "nvidia/cudnn/bin/",
    },
)
REQUIRED_DLLS = (
    "cublas64_12.dll",
    "cublaslt64_12.dll",
    "cudnn_ops_infer64_8.dll",
    "cudnn_cnn_infer64_8.dll",
)
_DLL_HANDLES: list[object] = []
_DLLS: list[object] = []


def emit(message: str) -> None:
    print(message, flush=True)


def human_size(value: int) -> str:
    amount = float(value)
    for unit in ("Б", "КБ", "МБ", "ГБ"):
        if amount < 1024:
            return f"{amount:.1f} {unit}"
        amount /= 1024
    return f"{amount:.1f} ТБ"


def nvidia_driver() -> tuple[str, tuple[int, int]] | None:
    windir = Path(os.environ.get("WINDIR", r"C:\Windows"))
    candidates = [
        shutil.which("nvidia-smi"),
        str(windir / "System32" / "nvidia-smi.exe"),
        str(Path(os.environ.get("ProgramFiles", r"C:\Program Files")) / "NVIDIA Corporation" / "NVSMI" / "nvidia-smi.exe"),
    ]
    for executable in dict.fromkeys(item for item in candidates if item):
        try:
            result = subprocess.run(
                [executable, "--query-gpu=name,driver_version", "--format=csv,noheader"],
                capture_output=True, text=True, timeout=10, check=True,
            )
            name, version_text = [part.strip() for part in result.stdout.strip().splitlines()[0].split(",", 1)]
            parts = version_text.split(".")
            return name, (int(parts[0]), int(parts[1]) if len(parts) > 1 else 0)
        except (OSError, subprocess.SubprocessError, ValueError, IndexError):
            continue
    return None


def sha256_file(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as source:
        for chunk in iter(lambda: source.read(4 * 1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()

def download_wheel(spec: dict[str, object], prior: int, total: int) -> Path:
    DOWNLOAD_ROOT.mkdir(parents=True, exist_ok=True)
    target = DOWNLOAD_ROOT / str(spec["file"])
    expected_size = int(spec["size"])
    expected_sha = str(spec["sha"])
    if target.is_file() and target.stat().st_size == expected_size:
        emit(f"STATUS:Проверяю SHA-256 {spec['name']}…")
        if sha256_file(target) == expected_sha:
            return target
        target.unlink()

    partial = target.with_suffix(target.suffix + ".part")
    if partial.exists() and partial.stat().st_size >= expected_size:
        partial.unlink()
    offset = partial.stat().st_size if partial.exists() else 0
    headers = {"User-Agent": "kranval-audio/1.3.0", "Accept-Encoding": "identity"}
    if offset:
        headers["Range"] = f"bytes={offset}-"
    emit(f"STATUS:Загружаю {spec['name']} с официального PyPI…")
    request = urllib.request.Request(str(spec["url"]), headers=headers)
    with urllib.request.urlopen(request, timeout=90) as response:
        if offset and response.status == 206:
            if not response.headers.get("Content-Range", "").startswith(f"bytes {offset}-"):
                raise RuntimeError("Сервер вернул неверный диапазон для продолжения загрузки.")
            mode = "ab"
        else:
            offset = 0
            mode = "wb"
        downloaded = offset
        reported_at = 0.0
        with partial.open(mode) as output:
            while True:
                block = response.read(4 * 1024 * 1024)
                if not block:
                    break
                output.write(block)
                downloaded += len(block)
                now = time.monotonic()
                if now - reported_at >= 0.5:
                    reported_at = now
                    ratio = min(0.999, (prior + downloaded) / total)
                    emit(f"DOWNLOAD_PROGRESS:{ratio:.5f}:{human_size(prior + downloaded)} / {human_size(total)}")

    if not partial.is_file() or partial.stat().st_size != expected_size:
        actual = partial.stat().st_size if partial.exists() else 0
        raise RuntimeError(f"Размер {spec['name']} не совпадает: {actual} из {expected_size} байт.")
    emit(f"STATUS:Проверяю контрольную сумму {spec['name']}…")
    if sha256_file(partial) != expected_sha:
        partial.unlink(missing_ok=True)
        raise RuntimeError(f"SHA-256 {spec['name']} не совпала. Пакет удалён.")
    partial.replace(target)
    return target


def extract_wheel_dlls(
    wheel: Path, prefix: str, destination: Path, notices: Path, seen: set[str]
) -> list[str]:
    extracted: list[str] = []
    with zipfile.ZipFile(wheel, "r") as archive:
        corrupt = archive.testzip()
        if corrupt:
            raise RuntimeError(f"Повреждён wheel {wheel.name}: {corrupt}")
        for info in archive.infolist():
            if info.is_dir():
                continue
            member_name = info.filename.lower()
            if ".dist-info/" not in member_name:
                continue
            leaf_name = PurePosixPath(member_name).name
            notice_names = {"license", "license.txt", "notice", "notice.txt", "copying", "copying.txt", "metadata"}
            if leaf_name not in notice_names:
                continue
            suffix = "METADATA.txt" if leaf_name == "metadata" else f"{leaf_name.upper().replace('.', '-')}.txt"
            notice_name = f"{wheel.stem}-{suffix}"
            with archive.open(info, "r") as source, (notices / notice_name).open("wb") as target:
                shutil.copyfileobj(source, target, length=64 * 1024)

        members = [
            item for item in archive.infolist()
            if item.filename.startswith(prefix)
            and PurePosixPath(item.filename).name.lower() in REQUIRED_DLLS
            and not item.is_dir()
        ]
        if not members:
            raise RuntimeError(f"В {wheel.name} не найдены DLL в {prefix}.")
        for member in members:
            relative = PurePosixPath(member.filename)
            if ".." in relative.parts or relative.is_absolute():
                raise RuntimeError(f"Небезопасный путь в wheel: {member.filename}")
            name = relative.name
            key = name.lower()
            if key in seen:
                raise RuntimeError(f"В NVIDIA wheels повторяется DLL {name}.")
            with archive.open(member, "r") as source, (destination / name).open("wb") as target:
                shutil.copyfileobj(source, target, length=4 * 1024 * 1024)
            seen.add(key)
            extracted.append(name)
    return extracted


def verify_runtime(directory: Path) -> int:
    missing = [name for name in REQUIRED_DLLS if not (directory / name).is_file()]
    if missing:
        raise RuntimeError("Не найдены обязательные NVIDIA DLL: " + ", ".join(missing))
    try:
        _DLL_HANDLES.append(os.add_dll_directory(str(directory)))
        import ctranslate2
        package_dir = Path(ctranslate2.__file__).resolve().parent
        _DLL_HANDLES.append(os.add_dll_directory(str(package_dir)))
        for name in REQUIRED_DLLS:
            _DLLS.append(ctypes.WinDLL(str(directory / name)))
        count = int(ctranslate2.get_cuda_device_count())
    except Exception as exc:
        raise RuntimeError(f"Не удалось загрузить CUDA/cuDNN через CTranslate2: {exc}") from exc
    if count < 1:
        raise RuntimeError("CTranslate2 не обнаружил NVIDIA GPU после загрузки CUDA/cuDNN.")
    return count

def install() -> None:
    if os.name != "nt":
        raise RuntimeError("Установка NVIDIA runtime поддерживается только в Windows.")
    detected = nvidia_driver()
    if detected is None:
        raise RuntimeError("NVIDIA GPU или nvidia-smi не обнаружены.")
    gpu_name, driver = detected
    if driver < (528, 33):
        raise RuntimeError(
            f"Для CUDA 12 требуется драйвер NVIDIA 528.33 или новее. "
            f"Обнаружен {driver[0]}.{driver[1]}."
        )

    total_size = sum(int(item["size"]) for item in WHEELS)
    free_space = shutil.disk_usage(RUNTIME_ROOT.parent if RUNTIME_ROOT.parent.exists() else APP_ROOT).free
    if free_space < total_size + 1_300_000_000:
        raise RuntimeError(
            "Для загрузки и распаковки CUDA/cuDNN требуется около 2,3 ГБ свободного места."
        )

    wheels: list[Path] = []
    completed = 0
    for spec in WHEELS:
        wheel = download_wheel(spec, completed, total_size)
        wheels.append(wheel)
        completed += int(spec["size"])

    emit("STATUS:Проверяю архивы NVIDIA и извлекаю DLL…")
    RUNTIME_ROOT.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="kranval-cuda-", dir=RUNTIME_ROOT.parent) as temp:
        stage = Path(temp) / "runtime"
        bin_dir = stage / "bin"
        notices_dir = stage / "ThirdPartyNotices"
        bin_dir.mkdir(parents=True)
        notices_dir.mkdir()

        seen: set[str] = set()
        for spec, wheel in zip(WHEELS, wheels, strict=True):
            extract_wheel_dlls(wheel, str(spec["prefix"]), bin_dir, notices_dir, seen)

        missing = [name for name in REQUIRED_DLLS if name.lower() not in seen]
        if missing:
            raise RuntimeError(
                "В официальных NVIDIA wheels отсутствуют DLL: " + ", ".join(missing)
            )

        (notices_dir / "NVIDIA-RUNTIME-NOTICE.txt").write_text(
            "kranval audio — NVIDIA CUDA/cuDNN runtime components\n\n"
            "These NVIDIA proprietary runtime DLLs are downloaded directly "
            "from NVIDIA-published PyPI packages after the user accepts "
            "the applicable NVIDIA license terms in the application.\n\n"
            f"cuBLAS: {WHEELS[0]['file']}\nSHA-256: {WHEELS[0]['sha']}\n"
            f"Source: {WHEELS[0]['url']}\n\n"
            f"cuDNN: {WHEELS[1]['file']}\nSHA-256: {WHEELS[1]['sha']}\n"
            f"Source: {WHEELS[1]['url']}\n\n"
            "CUDA EULA: https://docs.nvidia.com/cuda/eula/\n"
            "cuDNN EULA: https://docs.nvidia.com/deeplearning/cudnn/latest/reference/eula.html\n",
            encoding="utf-8",
        )

        backup = RUNTIME_ROOT.with_name("cuda12.old")
        moved_existing = False
        try:
            if backup.exists():
                shutil.rmtree(backup)
            if RUNTIME_ROOT.exists():
                RUNTIME_ROOT.rename(backup)
                moved_existing = True
            stage.rename(RUNTIME_ROOT)
        except Exception:
            if moved_existing and backup.exists() and not RUNTIME_ROOT.exists():
                backup.rename(RUNTIME_ROOT)
            raise
        if backup.exists():
            shutil.rmtree(backup, ignore_errors=True)

    emit("STATUS:Проверяю загрузку cuBLAS/cuDNN и обнаружение GPU…")
    count = verify_runtime(RUNTIME_BIN)
    for wheel in wheels:
        wheel.unlink(missing_ok=True)

    emit(f"STATUS:NVIDIA runtime установлен. GPU: {gpu_name} · устройств: {count}")
    emit(
        f"DOWNLOAD_PROGRESS:1.0:{human_size(total_size)} · "
        "SHA-256 и проверка CUDA пройдены"
    )


def main() -> int:
    if len(sys.argv) != 3 or sys.argv[1:] != ["install", "--nvidia-eula-accepted"]:
        emit("ERROR:Перед установкой требуется согласие с лицензиями NVIDIA в приложении.")
        return 2
    try:
        install()
        return 0
    except Exception as exc:
        emit(f"ERROR:{exc}")
        return 1


if __name__ == "__main__":
    raise SystemExit(main())