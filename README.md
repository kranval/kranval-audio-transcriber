# kranval audio

<p align="center">
  <img src="Resources/kranval-icon.png" alt="kranval audio icon" width="160">
</p>

**kranval audio** is a local audio and video transcription app for macOS and Windows. Recognition runs on the user's computer; source recordings are not uploaded to a cloud transcription service.

| Platform | macOS 14+ · Apple Silicon (M1 or newer); Windows 10/11 x64 |
|---|---|
| macOS build | 1.1.0 |
| Windows preview | 1.2.0 |
| Interfaces | SwiftUI (macOS), PySide6 (Windows) |
| Recognition | Whisper on both platforms; Qwen3-ASR (MLX) on macOS |
| Acceleration | MLX on Apple Silicon; NVIDIA CUDA 11.8 or CPU on Windows |
| Runtime | Bundled CPython 3.12 |

[Русская версия README](README_RU.md)

## Features

- Drag-and-drop files or choose them in the native file picker.
- Whisper Small, Base, Medium, Large-v3 Turbo and Large-v3.
- Qwen3-ASR 0.6B and 1.7B on Apple Silicon through MLX (macOS only).
- In-app model downloads with progress reporting and cache validation.
- Russian, English and automatic language detection.
- Edit the transcript, copy it, or save UTF-8 TXT beside the source file.
- Built-in FFmpeg handles audio and video formats.
- Local transcription after the selected model has downloaded.
- NVIDIA GPU acceleration on supported Windows systems, with automatic CPU fallback when CUDA or free VRAM is unavailable.

## Download and install

Download the platform-specific files from [GitHub Releases](https://github.com/kranval/kranval-audio-transcriber/releases).

### Windows 10/11 x64 — preview 1.2.0

> **Windows preview upload is incomplete. Do not install from the release page yet.** The required BIN volumes and NVIDIA assets have not all been uploaded. The release page is marked accordingly; wait until the complete asset list is present.

There are two Windows editions. Choose one; do not download both.

**CPU edition — recommended if you do not need NVIDIA CUDA**
- Download **kranval-audio-1.2.0-windows-x64-cpu-setup.exe**
- Download **kranval-audio-1.2.0-windows-x64-cpu-setup-1.bin**
- Download **SHA256SUMS.txt**
- Total download: about **279 MiB**. Installed application: about **0.89 GB**.

This edition runs Whisper on the CPU and works without an NVIDIA GPU or CUDA driver.

**NVIDIA edition — for CUDA acceleration**
- Download **kranval-audio-1.2.0-windows-x64-setup.exe**
- Download **kranval-audio-1.2.0-windows-x64-setup-1.bin**
- Download **kranval-audio-1.2.0-windows-x64-setup-2.bin**
- Download **SHA256SUMS.txt**
- Total download: about **2.47 GB**. Installed application: about **4.73 GB**.

This edition includes PyTorch with CUDA 11.8. It detects a compatible NVIDIA GPU and uses it when the selected model fits in available VRAM. It falls back to CPU when CUDA is unavailable or the model does not fit.

Open the [Windows 1.2.0 preview release](https://github.com/kranval/kranval-audio-transcriber/releases/tag/windows-v1.2.0-preview) and download the complete file set for the edition you chose. Keep the Setup executable and every matching .bin file together in the same folder. Run the Setup executable; the .bin files are required data volumes and must not be renamed or moved during installation.

Both editions install per-user under LocalAppData Programs, create a Start menu shortcut and register an uninstaller. Administrator rights are not normally required. On first launch, the app may request UAC permission to install or update the official Microsoft Visual C++ x64 runtime included in the package.

Speech-model weights are not included. Choose a model after the first launch and download it from the app. Whisper Small is selected by default and is a balanced choice for most recordings. On a 4 GB NVIDIA card such as the GTX 1650, use the NVIDIA edition with Whisper Small. Larger models need more VRAM; the app falls back to CPU when they do not fit.

The Setup files are not signed with a kranval publisher certificate. Windows SmartScreen may therefore show an unknown-publisher warning. Verify downloaded files against SHA256SUMS.txt before running them. Do not disable Microsoft Defender or Windows security globally.

See the [Windows installation and build guide](Windows/README.md).

### macOS — build 1.1.0

1. Download \`kranval-audio-1.1.0-AppleSilicon.dmg\` from GitHub Releases.
2. Open the DMG.
3. Drag **kranval audio.app** to **Applications**.
4. Eject the DMG and launch kranval audio from Applications.
5. On first launch, choose a recognition model and click **Download model**.

The app bundle already contains CPython, Whisper, PyTorch, MLX, Qwen3-ASR and FFmpeg 8.1.4. AVFoundation is used first; the bundled LGPL FFmpeg is an automatic fallback for formats macOS cannot decode. No Homebrew, external Python, FFmpeg or Terminal installer is required.

Model weights are downloaded separately after the user chooses a model. They are intentionally not included in the DMG.

#### First launch and Gatekeeper

The unsigned public preview is ad-hoc signed and not notarized by Apple. macOS may show a security warning the first time you open it.

1. Try to open **kranval audio** once and close the warning.
2. Open **System Settings → Privacy & Security**.
3. In the Security section, select **Open Anyway** next to the kranval audio warning.
4. Confirm **Open** and launch the app again.

This approval applies only to kranval audio. Do not disable Gatekeeper globally. The bilingual installation guide is in [docs/INSTALL.md](docs/INSTALL.md).

## Requirements

### macOS
- Apple Silicon Mac (M1 or newer).
- macOS 14 or newer.
- Internet connection to download the selected recognition model.

### Windows
- Windows 10 or Windows 11, 64-bit.
- An internet connection for the first model download.
- NVIDIA GPU and a compatible driver for CUDA acceleration; otherwise Whisper runs on CPU.
- Microsoft Visual C++ Redistributable x64. The app includes the official installer and requests UAC permission if an update is needed.

No separate Python, package manager or media converter is required on either platform.

Model weights are stored in the user's standard caches. Recordings, model weights and application runtime are not committed to the source repository.

## Build from source

### macOS

~~~bash
git clone https://github.com/kranval/kranval-audio-transcriber.git
cd kranval-audio-transcriber
Scripts/build_python_runtime.sh
Scripts/build_app.sh
open "build/kranval audio.app"
Scripts/package_dmg.sh
~~~

The macOS build scripts download a pinned standalone CPython runtime, prepare Whisper and MLX dependencies, and compile FFmpeg 8.1.4 from the official source with GPL, nonfree and version3 components disabled.

### Windows

Install Python 3.12 x64, Microsoft Visual C++ Redistributable x64 and [Inno Setup 7](https://jrsoftware.org/inno-setup/downloads). Then open PowerShell in the repository root:

~~~powershell
Set-ExecutionPolicy -Scope Process Bypass
.\Windows\build.ps1
~~~

The script builds the bundled runtime, downloads and verifies LGPL FFmpeg, creates the portable app folder and ZIP, then compiles the multi-part Windows Setup installer. Each Setup data volume is kept below GitHub's 2 GiB per-file release limit. Use \`-SkipInstaller\` to build only the portable folder and ZIP.

See [Windows/README.md](Windows/README.md) for details.

## Model downloads

Choose a model in kranval audio and click **Download model**. The app checks the local cache, downloads missing files, displays progress and verifies available model metadata/checksums. Qwen models on macOS are downloaded through Hugging Face Hub using pinned revisions.

## Privacy and licensing

- Audio and video are processed locally and are not sent to a transcription server.
- The app connects to model providers only to download model weights.
- kranval audio source code is distributed under the MIT License.
- Third-party libraries, FFmpeg and models retain their own licenses.

See PRIVACY.md, LICENSE and THIRD_PARTY_NOTICES.md.

## Project structure

~~~text
Sources/          SwiftUI app and AVFoundation / FFmpeg media preparation (macOS)
Backend/          Shared Python transcription and model-management code
Scripts/          macOS runtime, build, packaging and release scripts
Windows/          Windows UI, runtime requirements, Inno Setup and build scripts
Resources/        App metadata and source icon
docs/             Architecture, licensing and release documentation
.github/          CI, release automation, Dependabot and issue templates
~~~

## Contributing

See CONTRIBUTING.md. Do not add recordings, transcripts, model weights, caches, personal data or credentials to the repository.
