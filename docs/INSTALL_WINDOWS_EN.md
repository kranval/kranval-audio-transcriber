# Installing kranval audio on Windows

This guide describes the Windows x64 build **1.3.0**.

> **Release status:** build 1.3.0 has been tested on test computers, but the public installer has not been released yet. The project is completing a review of bundled binary-component licenses and the source of the optional CUDA runtime. Do not download the test Setup from unofficial sources.

The older [Windows 1.2.0 preview](https://github.com/kranval/kranval-audio-transcriber/releases/tag/windows-v1.2.0-preview) is explicitly marked as incomplete. **Do not install it.**

## Requirements

- Windows 10 or Windows 11, 64-bit.
- Internet access for the first model download.
- Microsoft Visual C++ Redistributable x64. The app includes the official installer and checks the runtime on first launch.
- An NVIDIA GPU is optional. CPU transcription works without CUDA.

## Installer size and installation

The tested build contains one file:

`kranval-audio-1.3.0-windows-x64-setup.exe`

Its size is **139,464,200 bytes (133.00 MiB)**. A clean installation uses about **530 MiB**. These measurements refer to the local test build; the checksum and download link will be added after the official release is published.

Per-user installation defaults to:

`%LOCALAPPDATA%\Programs\kranval audio`

Setup creates a Start menu shortcut and a desktop shortcut (enabled by default). The application and shortcut icons are bundled. The app uses its embedded CPython runtime; a system Python installation is not required.

## First launch and model download

Speech-model weights are not included in Setup. Choose a model in the app and click **Download**. Files are stored in the user's Hugging Face cache and reused on later launches.

Available Whisper models:

| Model | Approximate size | Estimated VRAM |
|---|---:|---:|
| Base | 141 MiB | from 1.35 GiB |
| Small | about 460 MiB | from 2.45 GiB |
| Medium | varies by revision | about 5.5 GiB |
| Large-v3 Turbo | varies by revision | about 6.5 GiB |
| Large-v3 | varies by revision | about 10.5 GiB |

These are estimates, not guaranteed memory requirements. Actual use depends on compute type, recording length and concurrent workload. Small is marked as recommended for most recordings; Base is smaller and faster but less accurate.

## Optional NVIDIA acceleration

The application starts in CPU mode. When an NVIDIA GPU is available, click **Connect NVIDIA**. The app checks the driver and whether CUDA 12 / cuDNN 8 libraries are available.

CTranslate2 4.4.x requires NVIDIA driver **528.33 or newer**. A full CUDA Toolkit installation is not required. If compatible libraries are already available, the app uses them. Otherwise it offers a separate runtime archive download of about **447 MiB**. This runtime is not part of Setup and is downloaded only after the user explicitly opts in.

If the GPU or CUDA runtime is unavailable, the application continues on CPU. Full validation of CUDA installation and GPU inference across a range of NVIDIA cards is still part of the release checklist; treat GPU acceleration as an additional preview feature until that validation is complete.

## Privacy and output

Audio and video are opened and processed locally. Source recordings are not sent to a cloud transcription service. Internet access is used to download the selected model and, when explicitly requested, the optional NVIDIA runtime.

You can edit the transcript, copy it or save it as UTF-8 TXT beside the source media.

## Verify and uninstall

After the release is published, download `SHA256SUMS.txt` alongside Setup and verify the checksum before running it. The current test build is not signed with a kranval publisher certificate, so Windows SmartScreen may show an unknown-publisher warning. Do not disable Microsoft Defender or Windows security globally.

Uninstall through **Windows Settings → Apps → Installed apps → kranval audio**. Downloaded models remain in the user's cache and are not removed automatically.

## Build from source

Developer and build instructions are in [Windows/README.md](../Windows/README.md).
