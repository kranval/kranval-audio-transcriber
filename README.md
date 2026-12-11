# kranval audio

<p align="center"><img src="Resources/kranval-icon.png" alt="kranval audio icon" width="160"></p>

**kranval audio** is a desktop application for transcribing audio and video files locally. Recognition runs on your computer; recordings are not uploaded to a transcription service.

| Platform | Supported system | Current build |
|---|---|---|
| macOS | macOS 14+, Apple Silicon (M1 or newer) | 1.1.0 |
| Windows | Windows 10/11, x64 | 1.3.0 test candidate |

[Русская версия](README_RU.md)

## Features

- Transcribe Russian and English speech, with automatic language detection.
- Open common audio and video formats: WAV, MP3, M4A, FLAC, OGG/Opus, MP4, MOV, AVI, MKV and WebM.
- Choose a Whisper model and download it directly in the app.
- Follow model download progress and reuse the local model cache.
- Edit the transcript, copy it, or save it as UTF-8 TXT next to the source file.
- Process recordings locally after downloading a model. No telemetry or advertising SDKs.

## Platforms and recognition engines

| Platform | Engine | Acceleration |
|---|---|---|
| macOS, Apple Silicon | Whisper; Qwen3-ASR | MLX / Metal |
| Windows x64 | Faster-Whisper + CTranslate2 | CPU; optional NVIDIA CUDA 12 / cuDNN 8 |

The Windows installer does not include Qwen3-ASR or MLX. The macOS version does not use the Windows CUDA runtime.

## Download

Official downloads are published on [GitHub Releases](https://github.com/kranval/kranval-audio-transcriber/releases).

### Windows 1.3.0 — test candidate

The Windows 1.3.0 candidate is built and has passed installation, launch, CPU transcription and uninstall checks on the build computer. It is intended for additional testing on independent Windows 10/11 x64 computers.

**The installer is not attached to a public release yet.** The binary is being held while the licenses of external libraries bundled in FFmpeg are checked. Actual NVIDIA CUDA transcription has passed on the build host with a GTX 1650; independent tests on other NVIDIA GPUs are still required.

The previous [Windows 1.2.0 preview](https://github.com/kranval/kranval-audio-transcriber/releases/tag/windows-v1.2.0-preview) is incomplete. Do not download or install it.

For the current test record, required files and installation instructions, see:
- [Windows installation guide](docs/INSTALL_WINDOWS_EN.md)
- [Windows 1.3.0 release audit](docs/WINDOWS-RELEASE-AUDIT.md)
- [FFmpeg license audit](docs/FFMPEG-LICENSE-AUDIT.md)
- [Candidate artifact checksums](docs/SHA256SUMS_WINDOWS_CANDIDATE.md)
- [Windows third-party notices](THIRD_PARTY_NOTICES_WINDOWS.md)

### macOS 1.1.0

Download the DMG from the [macOS 1.1.0 release](https://github.com/kranval/kranval-audio-transcriber/releases/tag/unsigned-v1.1.0), move **kranval audio.app** to Applications and follow the [installation and Gatekeeper guide](docs/INSTALL_EN.md).

The app bundle includes its Python runtime and recognition dependencies. Model weights are downloaded separately from within the app.

## Windows recognition and NVIDIA acceleration

The base Windows installer contains the interface, embedded CPython, Faster-Whisper and CTranslate2. It works on CPU and does not require an NVIDIA GPU.

NVIDIA acceleration is optional. The app checks for compatible driver and runtime components. When needed, it offers to download the pinned CUDA/cuDNN runtime after showing the applicable NVIDIA terms and asking for the user's consent. GPU device detection alone does not guarantee that CUDA inference is available; confirm with a real transcription.

If CUDA initialization or inference fails, the backend can fall back to CPU.

## Installation and privacy

No separate Python, package manager or media converter is required on a target computer. The selected speech model is downloaded on first use and stored in the user's model cache.

Recordings and transcripts remain on the computer. Internet access is used to download the selected model and, when explicitly requested, the optional NVIDIA runtime.

See [PRIVACY.md](PRIVACY.md).

## Build from source

See [Windows/README.md](Windows/README.md) and [CONTRIBUTING.md](CONTRIBUTING.md). macOS build and packaging scripts are in `Scripts/`; Windows is built with `Windows/build.ps1`.

## License

The project's source code is MIT-licensed. Third-party libraries, binary runtime components and model weights retain their own licenses. See [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) and [THIRD_PARTY_NOTICES_WINDOWS.md](THIRD_PARTY_NOTICES_WINDOWS.md).

## Project structure

```text
Sources/          SwiftUI app and media preparation (macOS)
Backend/          Python transcription and model management
Scripts/          macOS build and packaging
Windows/          Windows UI, runtime and installer
Resources/        App metadata and icons
docs/             Guides, architecture and release notes
.github/          CI, automation and issue templates
```

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md). Do not commit recordings, transcripts, model weights, caches, personal data or credentials.