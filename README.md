# kranval audio

<p align="center">
  <img src="Resources/kranval-icon.png" alt="kranval audio icon" width="160">
</p>

**kranval audio** is a local audio and video transcription app for macOS. Recognition runs on your Mac; source recordings are not uploaded to a cloud transcription service.

| Platform | Apple Silicon (M1 or newer) · macOS 14+ |
|---|---|
| Version | 1.1.0 |
| Interface | SwiftUI |
| Recognition | OpenAI Whisper and Qwen3-ASR (MLX) |
| Media decoding | AVFoundation + bundled FFmpeg 8.1.4 fallback |
| Runtime | Bundled CPython 3.12 |

[Русская версия README](README_RU.md)

## Features

- Drag-and-drop files or choose them in Finder.
- Whisper Base, Medium, Large-v3 and Large-v3 Turbo.
- Qwen3-ASR 0.6B and 1.7B on Apple Silicon through MLX.
- In-app model downloads with progress reporting and cache validation.
- Russian, English and automatic language detection.
- Edit the transcript, copy it, or save UTF-8 TXT beside the source file.
- AVFoundation decodes supported files first; a bundled LGPL FFmpeg fallback handles formats macOS cannot read.
- Local transcription after the selected model has downloaded.

## Install the app

Download the DMG from [GitHub Releases](https://github.com/kranval/kranval-audio-transcriber/releases).

1. Open the DMG.
2. Drag **kranval audio.app** to **Applications**.
3. Eject the DMG and launch kranval audio from Applications.
4. On first launch, choose a recognition model and click **Download model**. The app displays download progress.

The app bundle already contains CPython, Whisper, PyTorch, MLX, Qwen3-ASR and FFmpeg 8.1.4. AVFoundation is used first; the bundled FFmpeg is an automatic fallback for formats macOS cannot decode. There is no Homebrew step, no external Python or FFmpeg installation and no Terminal installer.

Model weights are downloaded separately after the user chooses a model. They are large files and are intentionally not included in the DMG.

### First launch and Gatekeeper

The unsigned public preview is ad-hoc signed and not notarized by Apple. macOS may show a security warning the first time you open it.

1. Try to open **kranval audio** once and close the warning.
2. Open **System Settings → Privacy & Security**.
3. In the Security section, select **Open Anyway** next to the kranval audio warning.
4. Confirm **Open** and launch the app again.

This approval applies only to kranval audio. Do not disable Gatekeeper globally. The bilingual installation guide is in docs/INSTALL.md.

## Requirements

- Apple Silicon Mac (M1 or newer).
- macOS 14 or newer.
- Internet connection to download the selected recognition model.

No separate runtime, package manager or media converter is required.

Model weights are stored in the user's standard caches:

- Whisper: ~/.cache/whisper
- Qwen: Hugging Face Hub cache in ~/.cache/huggingface

The app runtime, recordings and model weights are not committed to the source repository.

## Build from source

~~~bash
git clone https://github.com/kranval/kranval-audio-transcriber.git
cd kranval-audio-transcriber

Scripts/build_python_runtime.sh
Scripts/build_app.sh
open "build/kranval audio.app"
~~~

The build scripts download a pinned standalone CPython runtime, build the Whisper wheel, resolve prebuilt Python dependencies for macOS 14 / Apple Silicon, and compile FFmpeg 8.1.4 from the official source with GPL, nonfree and version3 components disabled. Everything is packaged inside the app; nothing is installed globally.

Create a local DMG with:

~~~bash
Scripts/package_dmg.sh
~~~

Developer ID signing and Apple notarization are a separate optional release step. The unsigned preview does not require Apple Developer Program membership.

## Model downloads

Choose a model in kranval audio and click **Download model**. The app checks the local cache, downloads missing files, displays progress and verifies the Whisper model checksum. Qwen models are downloaded through Hugging Face Hub using pinned revisions.

Details: docs/model-downloads.md.

## Privacy and licensing

- Audio and video are processed locally and are not sent to a transcription server.
- The app connects to OpenAI and Hugging Face only to download model weights.
- kranval audio source code is distributed under the MIT License.
- Third-party libraries and models retain their own licenses.

See PRIVACY.md, LICENSE and THIRD_PARTY_NOTICES.md.

## Project structure

~~~text
Sources/          SwiftUI app and AVFoundation / FFmpeg media preparation
Backend/          Python transcription and model-management code
Scripts/          Embedded runtime, build, packaging and release scripts
Resources/        App metadata and source icon
docs/             Architecture, licensing and release documentation
.github/          CI, release automation, Dependabot and issue templates
~~~

## Contributing

See CONTRIBUTING.md. Do not add recordings, transcripts, model weights, caches, personal data or credentials to the repository.
