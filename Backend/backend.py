#!/usr/bin/env python3
"""kranval local audio and video transcription backend."""

from __future__ import annotations

import sys
import traceback
from pathlib import Path

WHISPER_MODELS = {
    "whisper-base": "base",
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


def emit(message: str) -> None:
    print(message, flush=True)


def transcribe(source: Path, engine: str, language: str) -> str:
    if engine in QWEN_MODELS:
        from mlx_qwen3_asr import transcribe as qwen_transcribe

        model_id = QWEN_MODELS[engine]
        emit(f"STATUS:Загружаю {model_id}…")
        from huggingface_hub import snapshot_download

        model_path = snapshot_download(
            repo_id=model_id,
            revision=QWEN_REVISIONS[engine],
            allow_patterns=QWEN_ALLOW_PATTERNS,
            local_files_only=True,
        )
        options = {"model": model_path, "verbose": True}
        if language != "auto":
            options["language"] = language
        result = qwen_transcribe(str(source), **options)
        return result.text if hasattr(result, "text") else str(result)

    if engine in WHISPER_MODELS:
        import whisper

        model_name = WHISPER_MODELS[engine]
        emit(f"STATUS:Загружаю Whisper {model_name}…")
        model = whisper.load_model(model_name)
        options = {"fp16": False, "verbose": False}
        if language != "auto":
            options["language"] = "ru" if language == "Russian" else "en"
        emit("STATUS:Распознаю запись…")
        result = model.transcribe(str(source), **options)
        return result.get("text", "").strip()

    raise ValueError(f"Неизвестная модель распознавания: {engine}")


def main() -> int:
    if len(sys.argv) != 4:
        emit("ERROR:Использование: backend.py <file> <model> <language>")
        return 2

    source = Path(sys.argv[1]).expanduser().resolve()
    engine = sys.argv[2]
    language = sys.argv[3]

    if not source.is_file():
        emit("STATUS:Файл не найден")
        return 2

    if engine not in WHISPER_MODELS and engine not in QWEN_MODELS:
        emit(f"ERROR:Неизвестная модель: {engine}")
        return 2

    output = source.with_suffix(".txt")

    try:
        emit("STATUS:Подготовка аудио…")
        text = transcribe(source, engine, language).strip()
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
