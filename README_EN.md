# kranval audio

<p align="center">
  <img src="Resources/kranval-icon.png" alt="kranval audio icon" width="160">
</p>

**kranval audio** is a local audio and video transcription app. Recognition runs on the user's computer; source recordings are not uploaded to a transcription server.

| Platform | Current build |
|---|---|
| macOS | 1.1.0 · Apple Silicon (M1 or newer) · macOS 14+ |
| Windows | 1.3.0 · Windows 10/11 x64 · installer publication pending |

The primary documentation language is Russian. See the [Russian README](README.md).

## Features

- Russian and English transcription with automatic language detection.
- Audio/video input including MP3, WAV, M4A, MP4, MOV, FLAC, OGG, OPUS, MKV and WEBM.
- In-app Whisper model selection and downloads.
- Editable transcript, clipboard copy and UTF-8 TXT export beside the source file.
- Local inference after model download. No telemetry or advertising SDKs.

## Platforms and engines

| Platform | Recognition | Acceleration |
|---|---|---|
| macOS, Apple Silicon | Whisper; Qwen3-ASR 0.6B/1.7B | MLX / Metal |
| Windows x64 | Faster-Whisper + CTranslate2 | CPU; optional NVIDIA CUDA 12 / cuDNN 8 |

Qwen3-ASR/MLX is not included in the Windows build. The macOS build does not use the Windows CUDA runtime.

## Downloads

Official published binaries are listed on [GitHub Releases](https://github.com/kranval/kranval-audio-transcriber/releases).

### macOS 1.1.0

Download the DMG from the [macOS 1.1.0 release](https://github.com/kranval/kranval-audio-transcriber/releases/tag/unsigned-v1.1.0), move the app to Applications and follow the [installation guide](docs/INSTALL_EN.md). Models are downloaded from the app.

### Windows 1.3.0

The 1.3.0 build has been tested. Its single Setup EXE is **139,464,200 bytes (133.00 MiB)**; a fresh installation uses about **530 MiB**. The Base model (about **141 MiB**) is downloaded separately.

The public installer is being held while bundled binary-component licenses and the optional CUDA runtime source are reviewed. The older [Windows 1.2.0 release](https://github.com/kranval/kranval-audio-transcriber/releases/tag/windows-v1.2.0-preview) is incomplete and must not be installed.

See the [Windows installation guide](docs/INSTALL_WINDOWS_EN.md) and [Windows 1.3.0 release audit](docs/WINDOWS-RELEASE-AUDIT.md) for requirements and the remaining release checks.

## Local processing and privacy

Source recordings and transcripts are not sent to a transcription server. Internet access is used to download the selected model and, when explicitly requested, the optional NVIDIA runtime. See [PRIVACY.md](PRIVACY.md).

## Build from source

See [Windows/README.md](Windows/README.md) and [CONTRIBUTING.md](CONTRIBUTING.md). macOS is built with scripts in `Scripts/`; Windows with `Windows/build.ps1`.

## License

The project source code is MIT-licensed. Third-party libraries, binary runtime components and model weights retain their own licenses. See [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).
