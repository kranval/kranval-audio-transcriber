# Architecture

## Overview

kranval audio is a native SwiftUI macOS app with an embedded Python inference runtime. The app is designed for Apple Silicon and macOS 14+.

## Components

- SwiftUI: window, file selection, model selection, download progress and transcript editing.
- AudioConverter.swift: tries AVFoundation / AVAssetReader first, then invokes the bundled FFmpeg 8.1.4 helper if the format cannot be decoded by macOS. Both paths produce mono 16 kHz signed 16-bit PCM WAV.
- Embedded CPython 3.12: interpreter and pinned recognition packages live inside Contents/Frameworks/Python.
- backend.py: loads the normalized WAV into a NumPy float32 array and calls Whisper or Qwen3-ASR.
- model_manager.py: checks caches and downloads selected model files with immutable Qwen revisions.

## Transcription flow

1. User selects or drops an audio/video file.
2. SwiftUI starts security-scoped access to the selected file.
3. AudioConverter first tries AVFoundation and then falls back to the bundled FFmpeg helper when needed; the output is temporary mono 16 kHz PCM WAV.
4. Swift launches the embedded Python interpreter directly with backend.py and the selected model/language.
5. The backend reads the normalized WAV into memory and passes the waveform to Whisper or Qwen3-ASR. FFmpeg is only used by the Swift media-preparation layer, not by the Python backend.
6. The transcript is written beside the original file. Temporary normalized audio is removed when the Python process exits.

## Model management

The SwiftUI app launches model_manager.py through the embedded CPython interpreter. The manager checks the existing Whisper and Hugging Face caches, downloads missing model weights, reports progress, and validates the expected files. Qwen models are pinned to immutable Hugging Face commit IDs.

## Runtime packaging

Scripts/build_python_runtime.sh downloads the pinned Python Build Standalone CPython archive, builds a local Whisper wheel, downloads binary dependencies for the declared macOS 14 arm64 minimum, installs them into the build cache, and verifies Whisper, PyTorch MPS, MLX Metal and Qwen3-ASR imports.

Scripts/build_app.sh copies the interpreter and Python packages into the app bundle, compiles the native Swift code, includes source backends and third-party notices, then signs the app bundle. The DMG contains only kranval audio.app and an Applications shortcut.

## Process protocol

The Python backend emits one record per line:

- STATUS:<message>
- PROGRESS:<fraction from 0 to 1>
- OUTPUT:<path to generated TXT>
- RESULT:<transcript text>

The model manager additionally emits:

- MODEL_STATUS:<model-id>:<loaded 0|1>:<cached bytes>
- DOWNLOAD_PROGRESS:<fraction>:<human-readable transfer details>
- ERROR:<message>

Keep protocol prefixes stable: the SwiftUI client parses them directly.
