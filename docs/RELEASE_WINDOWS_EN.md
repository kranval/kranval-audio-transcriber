# kranval audio 1.3.0 for Windows — release notes (draft)

Windows 1.3.0 is a CPU-first build for Windows 10/11 x64.

## Changes

- Faster-Whisper 1.2.1 + CTranslate2 4.4.0 replaces the larger PyTorch runtime.
- PyAV reads audio/video without a separate `ffmpeg.exe` or an intermediate WAV conversion.
- The main Setup excludes model weights, CUDA and cuDNN.
- NVIDIA runtime is a separate component and is downloaded only when explicitly requested.
- The application icon is embedded in the EXE, Setup and shortcuts.
- Desktop shortcut creation is enabled by default.

## Measurements

- Setup: 139,464,200 bytes (133.00 MiB).
- Clean install: about 530 MiB.
- Whisper Base: about 141 MiB, downloaded separately.
- Optional CUDA runtime: about 447 MiB, downloaded separately.

## Current status

These notes are a prepared draft. The public Windows 1.3.0 Setup will be published after the items in the [Windows release audit](WINDOWS-RELEASE-AUDIT.md) have been closed. Until then, this build should not be treated as an official public download.
