# kranval audio — Windows 10/11 x64

This guide covers the Windows application, end-user requirements, NVIDIA acceleration and developer build process.

## Windows 1.3.0 status

Version 1.3.0 is a **test candidate**. It has passed local CPU inference, GUI launch, media decoding, silent installation and uninstall tests on the build computer. It has not yet been approved as an unrestricted public release.

| Item | Candidate details |
|---|---|
| Installer | `kranval-audio-1.3.0-windows-x64-setup.exe` |
| Setup size | 142,781,201 bytes (about 136.1 MiB) |
| Fresh installation | about 461 MiB |
| Embedded Python | CPython 3.12.16 |
| Recognition | Faster-Whisper 1.2.1 / CTranslate2 4.4.0 |
| Media decoding | FFmpeg 9.1 shared runtime, separate process |
| GUI | PySide6 Essentials 6.12.1, reduced QtCore/Gui/Widgets |
| Model files | Downloaded separately on first use |
| NVIDIA CUDA/cuDNN | Optional; downloaded separately after consent |

**Do not use the old [Windows 1.2.0 preview](https://github.com/kranval/kranval-audio-transcriber/releases/tag/windows-v1.2.0-preview).** That release is incomplete.

## What the user needs

- Windows 10 or Windows 11, 64-bit.
- An internet connection for the first model download.
- No separate Python, FFmpeg or package manager is required.
- CPU recognition works without an NVIDIA GPU.
- For NVIDIA acceleration, a supported NVIDIA GPU and compatible driver are required.

The installer is not code-signed with a kranval publisher certificate. Windows SmartScreen may show an unknown-publisher warning. Do not disable Defender or SmartScreen globally; verify the installer checksum before running it.

## Install, first run and remove

1. Download the single Setup EXE from the matching GitHub preview release once it is published.
2. Verify it against `SHA256SUMS.txt`.
3. Run Setup. It installs per-user and creates a Start menu shortcut.
4. Launch **kranval audio**.
5. Choose a Whisper model and language. The first run downloads model weights to the user's Hugging Face cache.
6. Select a media file and click **Transcribe**.
7. To remove the app, use **Settings → Apps → Installed apps → kranval audio → Uninstall** or the Start menu uninstaller.

The app folder and bundled runtime are removed on uninstall. The Whisper model cache and the separate user download folder are retained.

## Supported media

The app decodes audio streams from common audio files and video containers, including WAV, MP3, M4A/AAC, FLAC, OGG/Opus, WebM, MP4, MOV and AVI. The decoder normalizes audio to 16 kHz, mono, float32 PCM before recognition. Video is used as a source of audio; the app does not perform video editing.

## Models

The app offers Whisper Base, Small, Medium, Large-v3 Turbo and Large-v3. Model weights are not included in the installer. They are downloaded separately and stored in the user cache; later runs reuse the cached files.

For an NVIDIA GPU with 4 GB VRAM, start with Base or Small. Medium and larger models may exceed available VRAM. CPU is available when the GPU runtime is missing or fails.

## NVIDIA CUDA acceleration

The base Setup does not contain CUDA/cuDNN. When the user selects **Connect NVIDIA**, the app checks the driver and existing runtime. If a compatible runtime is not found, it asks the user to review and accept the applicable NVIDIA license terms before downloading the pinned runtime packages.

- CTranslate2 4.4.x requires NVIDIA driver 528.33 or later for CUDA 12.
- CUDA/cuDNN are an optional add-on, not required for CPU recognition.
- The backend checks that CTranslate2 can see the GPU and attempts actual CUDA inference.
- A CUDA initialization or inference error should return to CPU mode where possible.

Device enumeration is not the same as a successful GPU transcription. The Windows 1.3.0 candidate detected a GTX 1650 on the build host, but an actual CUDA transcription was **not tested** in that session. Please test the NVIDIA path on a separate machine and report the GPU model, driver version and exact error/output.

## Build from source

### Requirements

- Windows x64 build host.
- Internet access for pinned Python runtime, wheels and FFmpeg source/binaries.
- Inno Setup 7.
- The project's Windows build script prepares the isolated build environment and embedded Python runtime.

### Build

From PowerShell in the repository root:

```powershell
Set-ExecutionPolicy -Scope Process Bypass
.\Windows\build.ps1
```

The build script verifies dependency hashes, patches Faster-Whisper so PyAV is not required for path decoding, installs pinned wheels without pulling undeclared dependencies, includes the separate FFmpeg runtime, prunes unused Qt modules and plugins, runs a runtime smoke test and compiles the Inno Setup installer.

The current candidate uses the pinned FFmpeg archive whose SHA-256 is checked by the script. It is configured as a shared LGPL build with GPL/nonfree options and x264/x265 disabled. Exact source commit and builder provenance are supplied in the separate FFmpeg source bundle.

### Tests

Run the regression suite from the repository root:

```powershell
.\.venv\Scripts\python.exe -m unittest discover -s tests -v
```

The candidate's recorded test results are in [WINDOWS-RELEASE-AUDIT.md](../docs/WINDOWS-RELEASE-AUDIT.md).

## Licensing and source materials

The app source code is MIT-licensed. The Windows runtime contains separately licensed components; the exact notices and source-code offers are provided in:

- [Windows third-party notices](../THIRD_PARTY_NOTICES_WINDOWS.md)
- [Windows dependency inventory](DEPENDENCY_LICENSES.md)
- [Windows source-code offer](../THIRD_PARTY_SOURCE_OFFER_WINDOWS.md)
- [Release audit](../docs/WINDOWS-RELEASE-AUDIT.md)

Qt/PySide/Shiboken source materials and an FFmpeg source/provenance archive are intended to accompany the Windows test candidate as separate release assets. The FFmpeg package also contains external libraries with their own licenses. Those DLL-level licenses and notices remain under review, so this build must not be presented as a fully cleared final public release until that review is complete.

## Project files

- `kranval_audio.py` — GUI and process management.
- `gpu_runtime.py` — optional CUDA/cuDNN runtime download and validation.
- `launcher.py` — native Windows launcher.
- `build.ps1` — embedded runtime and installer build.
- `installer.iss` — Inno Setup definition.
- `../Backend/backend.py` — media decode and recognition pipeline.
- `../Backend/model_manager.py` — model download and validation.