# kranval audio 1.3.0 — Windows installation

This guide is for the Windows 10/11 x64 test candidate.

## 1. Download and verify

The single installer is named `kranval-audio-1.3.0-windows-x64-setup.exe`.

The installer is not signed with a kranval publisher certificate. Windows SmartScreen may show an unknown-publisher warning. Verify its SHA-256 using the `SHA256SUMS.txt` file attached to the same GitHub release. Do not disable Defender or SmartScreen globally.

The installer is designed for per-user installation. No separate Python, FFmpeg or package manager is required.

## 2. Install and start

1. Download the Setup EXE and `SHA256SUMS.txt` from the same release.
2. Verify the file's SHA-256 checksum.
3. Run Setup and follow the prompts.
4. Start **kranval audio** from the Start menu or desktop shortcut.
5. On first launch, choose a Whisper model and language.
6. Select a media file and click **Transcribe**.

The first run downloads the selected model. Model files are stored in the user's local Hugging Face cache and reused later.

## 3. Supported files

The application extracts an audio stream from common audio files and video containers, including WAV, MP3, M4A/AAC, FLAC, OGG/Opus, MP4, MOV, AVI and WebM. Audio is normalized to mono, 16 kHz float32 PCM before recognition.

The app transcribes audio; it does not edit or re-encode video.

## 4. CPU and NVIDIA

CPU recognition works without a discrete GPU.

NVIDIA acceleration is optional. Choose **Connect NVIDIA** in the application. The app checks the driver and existing CUDA/cuDNN runtime. If a runtime download is needed, it displays the applicable NVIDIA terms and asks for explicit acceptance before downloading.

For CTranslate2 4.4.x with CUDA 12, use an NVIDIA driver version 528.33 or later. A GPU appearing in the device list does not guarantee that inference works; test with an actual transcription. If CUDA initialization or inference fails, the backend can fall back to CPU.

The build host completed an actual Faster-Whisper Base transcription on a GTX 1650 (driver 621.47) using CTranslate2 4.4.0 and CUDA/cuDNN, with CUDA explicitly selected and no CPU fallback. This synthetic-speech smoke test validates the GPU path, not transcription accuracy; independent NVIDIA hardware remains untested. This verifies the existing validation installation; the draft installer has not yet been rebuilt from the corrected source tree.

## 5. Uninstall

Use **Settings → Apps → Installed apps → kranval audio → Uninstall**, or the uninstaller in the Start menu.

The application directory and bundled runtime are removed. The downloaded Whisper model cache and the separate user download folder are retained.

## 6. Test candidate status

The candidate passed on the build host:
- 27/27 unit and regression tests;
- CPU speech transcription through the bundled FFmpeg and Whisper Base;
- decoding tests for ten audio/video formats;
- GUI launch from the installed application;
- silent installation and complete uninstall.

CUDA inference has passed on the build host. The external-library licensing review for the FFmpeg binary is still pending, so this remains a test candidate, not an unrestricted final public release.

See [Windows release notes](RELEASE_WINDOWS_RU.md), [test audit](WINDOWS-RELEASE-AUDIT.md), [dependency notices](../THIRD_PARTY_NOTICES_WINDOWS.md) and [source-code offer](../THIRD_PARTY_SOURCE_OFFER_WINDOWS.md).
