# kranval audio 1.3.0 — Windows installation

This guide is for the Windows 10/11 x64 test candidate.

## 1. Download and verify

The installer is named kranval-audio-1.3.0-windows-x64-setup.exe.

The installer is not signed with a kranval publisher certificate. Windows SmartScreen may show an unknown-publisher warning. Verify its SHA-256 using SHA256SUMS.txt from the same GitHub release. Do not disable Defender or SmartScreen globally.

The installer is designed for per-user installation. No separate Python, FFmpeg or package manager is required.

## 2. Install and start

1. Download the Setup EXE and SHA256SUMS.txt from the same release.
2. Verify the installer checksum.
3. Run Setup and follow the wizard.
4. Start kranval audio from the Start menu or desktop shortcut.
5. On first launch, choose a Whisper model and language.
6. Select a media file and click Transcribe.

The selected model is downloaded on first use and stored in the local Hugging Face cache. Later launches reuse the cached model.

## 3. Supported files

The app extracts audio from WAV, MP3, M4A/AAC, FLAC, OGG/Opus, MP4, MOV, AVI and WebM. Audio is normalized to mono, 16 kHz float32 PCM before recognition.

The app transcribes audio from video; it does not edit or re-encode video.

## 4. CPU and NVIDIA

CPU recognition works without a discrete GPU.

NVIDIA acceleration is optional. Select Connect NVIDIA. The app checks the driver and existing CUDA/cuDNN runtime. If a download is required, it displays NVIDIA's terms and asks for explicit consent first.

CTranslate2 4.4.x with CUDA 12 requires NVIDIA driver 528.33 or later. A GPU appearing in the device list does not guarantee that GPU inference works; verify with an actual transcription. If CUDA initialization or inference fails, the backend can fall back to CPU.

The build host detected a GTX 1650, but did not complete a CUDA transcription. For independent testing, record the GPU model and driver version.

## 5. Uninstall

Use Settings → Apps → Installed apps → kranval audio → Uninstall, or the uninstaller in the Start menu.

The application directory and bundled runtime are removed. The Whisper model cache and the separate user download folder are retained.

## 6. Test candidate status

The build host passed 27/27 unit and regression tests, CPU speech transcription through FFmpeg and Whisper Base, decoding tests for ten media types, GUI launch from the installed application, installation and complete uninstall.

CUDA inference and external library licensing review for the FFmpeg binary are still pending. This is a test candidate, not an unrestricted final public release.

See RELEASE_WINDOWS_EN.md and WINDOWS-RELEASE-AUDIT.md.