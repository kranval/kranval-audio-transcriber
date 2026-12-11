#!/usr/bin/env python3
"""Local Faster-Whisper backend for kranval audio."""

from __future__ import annotations

import ctypes
import os
import shutil
import subprocess
import sys
import traceback
from pathlib import Path

MODEL_REPOS = {
    "whisper-base": ("Systran/faster-whisper-base", "ebe41f70d5b6dfa9166e2c581c45c9c0cfc57b66"),
    "whisper-small": ("Systran/faster-whisper-small", "536b0662742c02347bc0e980a01041f333bce120"),
    "whisper-medium": ("Systran/faster-whisper-medium", "08e178d48790749d25932bbc082711ddcfdfbc4f"),
    "whisper-large": ("Systran/faster-whisper-large-v3", "edaa852ec7e145841d8ffdb056a99866b5f0a478"),
    "whisper-turbo": ("mobiuslabsgmbh/faster-whisper-large-v3-turbo", "0a363e9161cbc7ed1431c9597a8ceaf0c4f78fcf"),
}
_CUDA_DLL_HANDLES: list[object] = []
_CUDA_DLLS: list[object] = []

MODEL_LABELS = {
    "whisper-base": "Base",
    "whisper-small": "Small",
    "whisper-medium": "Medium",
    "whisper-large": "Large-v3",
    "whisper-turbo": "Large-v3 Turbo",
}


def emit(message: str) -> None:
    print(message, flush=True)


def model_path_for(code: str) -> Path:
    from huggingface_hub import snapshot_download

    repo_id, revision = MODEL_REPOS[code]
    emit(f"STATUS:Проверяю локальную модель {MODEL_LABELS[code]}…")
    return Path(
        snapshot_download(
            repo_id=repo_id,
            revision=revision,
            allow_patterns=[
                "config.json",
                "model.bin",
                "preprocessor_config.json",
                "tokenizer.json",
                "vocabulary.json",
                "vocabulary.txt",
            ],
            local_files_only=True,
        )
    )


def _ffmpeg_executable() -> Path:
    configured = os.environ.get("KRANVAL_FFMPEG_EXE")
    candidates: list[Path] = [Path(configured)] if configured else []
    root = Path(__file__).resolve().parents[1]
    candidates.extend([
        root / "runtime" / "ffmpeg" / "bin" / "ffmpeg.exe",
        root / "runtime" / "ffmpeg" / "bin" / "ffmpeg",
        root / "build" / "windows" / "ffmpeg-extracted" / "bin" / "ffmpeg.exe",
    ])
    for candidate in candidates:
        if candidate.is_file():
            return candidate
    located = shutil.which("ffmpeg")
    if located:
        return Path(located)
    raise FileNotFoundError("Bundled FFmpeg was not found in runtime/ffmpeg/bin.")


def _decode_audio(source: Path):
    import numpy as np
    command = [
        str(_ffmpeg_executable()), "-hide_banner", "-nostdin", "-loglevel", "error",
        "-i", str(source), "-map", "0:a:0", "-vn", "-ac", "1", "-ar", "16000",
        "-c:a", "pcm_f32le", "-f", "f32le", "pipe:1",
    ]
    flags = getattr(subprocess, "CREATE_NO_WINDOW", 0) if os.name == "nt" else 0
    result = subprocess.run(
        command, stdin=subprocess.DEVNULL, stdout=subprocess.PIPE,
        stderr=subprocess.PIPE, check=False, creationflags=flags,
    )
    if result.returncode:
        detail = result.stderr.decode("utf-8", errors="replace").strip()
        raise RuntimeError("FFmpeg could not decode media" + (f": {detail[:2000]}" if detail else "."))
    if not result.stdout:
        raise RuntimeError("The selected media contains no decodable audio stream.")
    if len(result.stdout) % 4:
        raise RuntimeError("FFmpeg returned an invalid float32 PCM buffer.")
    audio = np.frombuffer(result.stdout, dtype="<f4")
    if not audio.size:
        raise RuntimeError("The selected media contains no audio samples.")
    return audio.astype(np.float32, copy=True)


def _transcribe_once(
    audio,
    model_path: Path,
    device: str,
    language: str,
) -> str:
    from faster_whisper import WhisperModel

    compute_type = "float16" if device == "cuda" else "int8"
    cpu_threads = max(1, int(os.environ.get("KRANVAL_CPU_THREADS", os.cpu_count() or 4)))
    emit(
        "STATUS:Использую NVIDIA GPU: "
        + os.environ.get("KRANVAL_GPU_NAME", "NVIDIA")
        if device == "cuda"
        else "STATUS:Использую CPU"
    )
    model = WhisperModel(
        str(model_path),
        device=device,
        compute_type=compute_type,
        cpu_threads=cpu_threads,
        num_workers=1,
    )
    emit("STATUS:Распознаю запись…")
    language_code = None
    if language != "auto":
        language_code = {"Russian": "ru", "English": "en"}.get(language, language.lower())

    segments, info = model.transcribe(
        audio,
        language=language_code,
        beam_size=5,
        vad_filter=False,
        condition_on_previous_text=True,
    )

    duration = float(getattr(info, "duration", 0.0) or 0.0)
    output_parts: list[str] = []
    last_percent = -1
    for segment in segments:
        output_parts.append(segment.text)
        if duration > 0:
            fraction = min(0.995, max(0.0, float(segment.end) / duration))
            percent = int(fraction * 100)
            if percent != last_percent:
                last_percent = percent
                emit(f"PROGRESS:{fraction:.5f}")

    emit("PROGRESS:1")
    return "".join(output_parts).strip()


def transcribe(source: Path, engine: str, language: str) -> str:
    if engine not in MODEL_REPOS:
        raise ValueError(f"Неизвестная модель: {engine}")
    if not source.is_file():
        raise FileNotFoundError(f"Файл не найден: {source}")

    model_path = model_path_for(engine)
    emit("STATUS:Decoding audio with FFmpeg...")
    audio = _decode_audio(source)
    requested_device = os.environ.get("KRANVAL_WHISPER_DEVICE", "cpu").lower()
    device = "cuda" if requested_device == "cuda" else "cpu"

    if device == "cuda":
        runtime_dir = os.environ.get("KRANVAL_CUDA_RUNTIME")
        try:
            if runtime_dir:
                _CUDA_DLL_HANDLES.append(os.add_dll_directory(runtime_dir))

            import ctranslate2

            # CTranslate2 ships cudnn64_8.dll in its own package directory.
            # Register it together with the separate NVIDIA runtime folder
            # before loading split cuDNN and cuBLAS libraries explicitly.
            package_dir = Path(ctranslate2.__file__).resolve().parent
            _CUDA_DLL_HANDLES.append(os.add_dll_directory(str(package_dir)))
            required_dlls = (
                "cublas64_12.dll",
                "cublasLt64_12.dll",
                "cudnn_ops_infer64_8.dll",
                "cudnn_cnn_infer64_8.dll",
            )
            if not runtime_dir:
                raise RuntimeError("NVIDIA CUDA runtime directory is not configured.")
            runtime_path = Path(runtime_dir)
            for dll_name in required_dlls:
                dll_path = runtime_path / dll_name
                if not dll_path.is_file():
                    raise FileNotFoundError(f"CUDA library is missing: {dll_name}")
                _CUDA_DLLS.append(ctypes.WinDLL(str(dll_path)))

            if ctranslate2.get_cuda_device_count() < 1:
                emit("STATUS:CUDA runtime недоступен. Переключаюсь на CPU…")
                device = "cpu"
        except Exception as exc:
            emit(f"STATUS:Не удалось подготовить CUDA runtime ({exc}). Переключаюсь на CPU…")
            device = "cpu"

    try:
        return _transcribe_once(audio, model_path, device, language)
    except Exception as exc:
        message = str(exc).lower()
        cuda_failure = device == "cuda" and any(
            marker in message
            for marker in (
                "out of memory",
                "cuda",
                "cublas",
                "cudnn",
                "cudart",
                "no nvidia",
                "failed to load",
                "dll load failed",
            )
        )
        if not cuda_failure:
            raise

        emit("STATUS:Ошибка GPU. Повторяю распознавание на CPU…")
        return _transcribe_once(audio, model_path, "cpu", language)


def main() -> int:
    if len(sys.argv) not in (4, 5):
        emit("ERROR:Использование: backend.py <audio-or-video-file> <model> <language> [output.txt]")
        return 2

    source = Path(sys.argv[1]).expanduser().resolve()
    engine = sys.argv[2]
    language = sys.argv[3]
    output = (
        Path(sys.argv[4]).expanduser().resolve()
        if len(sys.argv) == 5
        else source.with_suffix(".txt")
    )

    try:
        emit("STATUS:Подготавливаю Faster-Whisper…")
        text = transcribe(source, engine, language)
        output.parent.mkdir(parents=True, exist_ok=True)
        output.write_text(text + "\n", encoding="utf-8")
        emit(f"OUTPUT:{output}")
        emit("RESULT:" + text.replace("\n", " "))
        emit("STATUS:Распознавание завершено")
        emit("PROGRESS:1")
        return 0
    except Exception as exc:  # noqa: BLE001 - report backend errors to the UI
        emit("STATUS:Ошибка: " + str(exc))
        traceback.print_exc(file=sys.stdout)
        return 1


if __name__ == "__main__":
    raise SystemExit(main())
