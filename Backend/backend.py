#!/usr/bin/env python3
"""Local ASR backend for kranval audio.

The desktop shell converts media to mono 16 kHz PCM WAV before starting this
process. Both ASR engines receive an in-memory float32 waveform.
"""

from __future__ import annotations

import os
import sys
import traceback
import wave
from pathlib import Path

WHISPER_MODELS = {
    "whisper-base": "base",
    "whisper-small": "small",
    "whisper-medium": "medium",
    "whisper-large": "large-v3",
    "whisper-turbo": "turbo",
}
QWEN_MODELS = {
    "qwen06": "Qwen/Qwen3-ASR-0.6B",
    "qwen17": "Qwen/Qwen3-ASR-1.7B",
}
QWEN_REVISIONS = {
    "qwen06": "5eb144179a02acc5e5ba31e748d22b0cf3e303b0",
    "qwen17": "7278e1e70fe206f11671096ffdd38061171dd6e5",
}
QWEN_ALLOW_PATTERNS = ["*.json", "*.safetensors", "*.txt", "*.model"]
SAMPLE_RATE = 16_000


def emit(message: str) -> None:
    print(message, flush=True)


def load_normalized_audio(source: Path):
    """Load mono/16 kHz/16-bit PCM WAV as float32."""
    import numpy as np

    try:
        with wave.open(str(source), "rb") as wav:
            channels = wav.getnchannels()
            sample_width = wav.getsampwidth()
            sample_rate = wav.getframerate()
            frame_count = wav.getnframes()
            if channels != 1 or sample_width != 2 or sample_rate != SAMPLE_RATE:
                raise ValueError(
                    "Временный аудиофайл имеет неверный формат. "
                    "Ожидается mono PCM 16 bit / 16 kHz."
                )
            raw = wav.readframes(frame_count)
    except (wave.Error, EOFError) as exc:
        raise ValueError(f"Не удалось прочитать подготовленный WAV: {exc}") from exc

    if not raw:
        raise ValueError("В выбранном файле не найден аудиосигнал.")
    return np.frombuffer(raw, dtype="<i2").astype(np.float32) / 32768.0


def transcribe(source: Path, engine: str, language: str) -> str:
    audio = load_normalized_audio(source)

    if engine in QWEN_MODELS:
        from mlx_qwen3_asr import transcribe as qwen_transcribe
        from huggingface_hub import snapshot_download

        model_id = QWEN_MODELS[engine]
        emit(f"STATUS:Загружаю {model_id}…")
        model_path = snapshot_download(
            repo_id=model_id,
            revision=QWEN_REVISIONS[engine],
            allow_patterns=QWEN_ALLOW_PATTERNS,
            local_files_only=True,
        )
        options = {"model": model_path, "verbose": True}
        if language != "auto":
            options["language"] = language
        result = qwen_transcribe(audio, **options)
        return result.text if hasattr(result, "text") else str(result)

    if engine in WHISPER_MODELS:
        import whisper

        model_name = WHISPER_MODELS[engine]
        emit(f"STATUS:Загружаю Whisper {model_name}…")
        # The desktop shell makes a VRAM-aware choice before starting this process.
        # Always pass an explicit device: Whisper otherwise auto-selects CUDA and can
        # fail on a GPU that has a driver but insufficient free VRAM for this model.
        requested_device = os.environ.get("KRANVAL_WHISPER_DEVICE", "cpu").lower()
        device = requested_device if requested_device in {"cpu", "cuda"} else "cpu"
        import torch

        if device == "cuda" and not torch.cuda.is_available():
            emit("STATUS:CUDA недоступна, переключаюсь на CPU…")
            device = "cpu"

        if device == "cuda":
            gpu_name = os.environ.get("KRANVAL_GPU_NAME", torch.cuda.get_device_name(0))
            emit(f"STATUS:Использую NVIDIA GPU: {gpu_name}")
        else:
            reason = os.environ.get("KRANVAL_DEVICE_REASON", "")
            if reason:
                emit(f"STATUS:Использую CPU: {reason}")
            else:
                emit("STATUS:Использую CPU")

        options = {"fp16": device == "cuda", "verbose": False}
        if language != "auto":
            options["language"] = "ru" if language == "Russian" else "en"

        model = None
        try:
            model = whisper.load_model(model_name, device=device)
            emit("STATUS:Распознаю запись…")
            result = model.transcribe(audio, **options)
        except RuntimeError as exc:
            is_cuda_oom = device == "cuda" and (
                "out of memory" in str(exc).lower()
                or "cuda error: out of memory" in str(exc).lower()
            )
            if not is_cuda_oom:
                raise
            emit("STATUS:Не хватает видеопамяти. Повторяю распознавание на CPU…")
            del model
            torch.cuda.empty_cache()
            device = "cpu"
            options["fp16"] = False
            model = whisper.load_model(model_name, device="cpu")
            result = model.transcribe(audio, **options)

        return result.get("text", "").strip()

    raise ValueError(f"Неизвестная модель распознавания: {engine}")


def main() -> int:
    if len(sys.argv) not in (4, 5):
        emit("ERROR:Использование: backend.py <normalized.wav> <model> <language> [output.txt]")
        return 2

    source = Path(sys.argv[1]).expanduser().resolve()
    engine = sys.argv[2]
    language = sys.argv[3]
    output = Path(sys.argv[4]).expanduser().resolve() if len(sys.argv) == 5 else source.with_suffix(".txt")

    if not source.is_file():
        emit("STATUS:Подготовленный аудиофайл не найден")
        return 2
    if engine not in WHISPER_MODELS and engine not in QWEN_MODELS:
        emit(f"ERROR:Неизвестная модель: {engine}")
        return 2

    try:
        emit("STATUS:Загружаю аудиоданные…")
        text = transcribe(source, engine, language).strip()
        output.parent.mkdir(parents=True, exist_ok=True)
        output.write_text(text + "\n", encoding="utf-8")
        emit(f"OUTPUT:{output}")
        emit("RESULT:" + text.replace("\n", " "))
        emit("STATUS:Распознавание завершено")
        emit("PROGRESS:1")
        return 0
    except Exception as exc:  # noqa: BLE001 - report engine errors to the UI
        emit("STATUS:Ошибка: " + str(exc))
        traceback.print_exc(file=sys.stdout)
        return 1


if __name__ == "__main__":
    raise SystemExit(main())
