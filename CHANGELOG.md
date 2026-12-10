# Changelog

## 1.1.0 — kranval audio

- Renamed the user-facing app to kranval audio; kept the bundle identifier for update compatibility.
- Bundled relocatable CPython 3.12 and the complete Whisper, PyTorch, MLX and Qwen3-ASR runtime inside the app.
- Uses native AVFoundation decoding first, with bundled FFmpeg 8.1.4 as a fallback for additional media formats.
- Removed the Homebrew/Python/FFmpeg installation step and the separate Terminal installer from the DMG.
- The first launch only requires the one-time Gatekeeper approval for the unsigned preview; model weights are downloaded from the app.
- Bundled an LGPL-only FFmpeg helper built for macOS 14+ and include the corresponding source archive with releases.
- Updated licensing, privacy, architecture, SBOM and release workflows for a self-contained macOS package.

## 1.0.0 — initial public release candidate

- Native SwiftUI interface for local audio and video transcription.
- Whisper Base, Medium, Large-v3, and Large-v3 Turbo support.
- Qwen3-ASR 0.6B and 1.7B support through Apple MLX.
- Model cache detection and progress-aware downloads.
- Editable transcript with UTF-8 TXT export beside the source media.
- kranval source repository, initial app icon, privacy notice, MIT license, and third-party notices.
