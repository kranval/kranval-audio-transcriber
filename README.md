# kranval

<p align="center">
  <img src="Resources/kranval-icon.png" alt="kranval icon" width="160">
</p>

kranval — local audio and video transcription for macOS. Speech recognition runs on the Mac; source recordings are not uploaded to a transcription service.

| Platform | Apple Silicon (M1 or newer) · macOS 14+ |
| Version | 1.0.0 |
| Interface | SwiftUI |
| Engines | OpenAI Whisper and Qwen3-ASR (MLX) |

[Русская версия README](README_RU.md)

## Features

- Drag-and-drop and Finder file selection.
- Whisper Base, Medium, Large-v3, and Large-v3 Turbo.
- Qwen3-ASR 0.6B and 1.7B on Apple Silicon through MLX.
- Separate model download action with progress and cache detection.
- Russian, English, and automatic language detection.
- Editable transcript, clipboard copy, and UTF-8 TXT saved beside the source file.
- Local media processing after the selected model has been downloaded.

## Install the release build

Download the DMG from [GitHub Releases](https://github.com/kranval/kranval-audio-transcriber/releases). This first public build is ad-hoc signed and **not notarized**; macOS Gatekeeper may show a first-launch warning. Do not disable Gatekeeper globally. Follow the [bilingual installation and Gatekeeper guide](docs/INSTALL.md).

The DMG includes the app and `Install dependencies.command`. The installer uses Homebrew to install Python 3.12 and FFmpeg, then creates the app's isolated Python environment. Model weights are downloaded separately after you choose a model in kranval.

## Requirements

- Apple Silicon Mac (M1 or newer).
- macOS 14 or newer.
- Homebrew for Python 3.12 and FFmpeg.
- Internet access for dependencies and first-time model downloads.

The app runtime and Python environment are stored at:

    ~/Library/Application Support/kranval/

Model weights are stored in the standard local caches:

- Whisper: ~/.cache/whisper
- Qwen: Hugging Face Hub cache under ~/.cache/huggingface

Model weights, Python environments, and user recordings are not part of the Git repository or release DMG.

## Build from source

    git clone https://github.com/kranval/kranval-audio-transcriber.git
    cd kranval-audio-transcriber

    Scripts/bootstrap_dev.sh
    Scripts/build_app.sh
    open build/kranval.app

To create a local development DMG:

    Scripts/package_dmg.sh

Source builds use an ad-hoc signature and are intended for development. The public DMG is produced by a separate release pipeline using Developer ID, Hardened Runtime, and Apple notarization. GitHub Releases also includes a CycloneDX SBOM and SHA256 checksums. See docs/release-checklist.md and docs/release-secrets.md.

## Model downloads

Choose a model in kranval and click "Загрузить модель". The app checks the local cache, downloads missing files, reports progress, and verifies Whisper checkpoint hashes. Qwen files are downloaded through Hugging Face Hub.

See docs/model-downloads.md.

## Privacy and licensing

- Selected audio and video files are processed locally and are not uploaded to a transcription server.
- Model downloads connect to OpenAI and Hugging Face hosts.
- kranval source code is released under the MIT License.
- Third-party libraries and models retain their own licenses.

See PRIVACY.md, LICENSE, and THIRD_PARTY_NOTICES.md.

## Project structure

    Sources/          SwiftUI application
    Backend/          Python transcription and model management
    Scripts/          Runtime setup, build, packaging, and release
    Resources/        App metadata and source icon
    docs/             Architecture, licensing, and release guides
    .github/          CI, release automation, Dependabot, and issue templates

## Contributing

See CONTRIBUTING.md. Do not submit audio recordings, transcripts, model weights, caches, personal data, or credentials.
