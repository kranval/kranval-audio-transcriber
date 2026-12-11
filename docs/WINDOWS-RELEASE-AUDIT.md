# Windows 1.3.0 release candidate — verification record

Build date: 2026-12-11  
Target: Windows 10/11 x64  
Status: **test candidate; not an unrestricted final public release.**

## Release artifacts

| Artifact | Size | SHA-256 |
|---|---:|---|
| kranval-audio-1.3.0-windows-x64-setup.exe | 142,781,201 bytes | `2eff94e23e177d8b8ad49bdb77abc8a71b40775158b3834b31ff083fed006d6f` |
| kranval-audio-1.3.0-qt-source.zip | 69,778,635 bytes | `66b1af930c26d6a43f6ca12124acdf41cb01217e83508d9dd7b45fb45028bd97` |
| kranval-audio-1.3.0-ffmpeg-source.zip | 18,344,427 bytes | `5db4ac32578fd624e3fa5e47caf8316be93924f3d214dd583e4e45e67c7e7d43` |

The Setup is unsigned. Windows SmartScreen may show an unknown-publisher warning. Verify the hash before running it.

## Verified on the build host

| Check | Result |
|---|---|
| Python compilation: backend and patch scripts | PASS |
| PowerShell parser: Windows/build.ps1 | PASS |
| Unit/regression suite | PASS — 27/27 |
| Faster-Whisper no-PyAV patch | PASS — import and metadata smoke test |
| PyAV absence in embedded runtime | PASS — no av package or dist-info |
| FFmpeg profile | PASS — LGPL v3 build; GPL/nonfree options absent; x264/x265 disabled |
| FFmpeg archive SHA-256 | PASS — pinned archive verified by build script |
| Real media decoding | PASS — WAV, MP3, M4A/AAC, FLAC, OGG/Opus, WebM/Opus, MP4, AVI, WMA and MOV |
| Minimal Qt runtime / MainWindow smoke | PASS — window created; 5 model choices and 3 language choices |
| Embedded runtime smoke | PASS — CPython 3.12.16, Faster-Whisper 1.2.1, CTranslate2 4.4.0 |
| Installed launcher | PASS — opened visible kranval audio window |
| Real CPU inference | PASS — Windows SAPI test speech processed through bundled FFmpeg and Whisper Base |
| Silent install | PASS — Inno Setup completed in isolated temporary directory |
| Uninstall | PASS — all app files and __pycache__ removed; model cache and user download folder preserved |
| CUDA device visibility | PASS — CTranslate2 detected one NVIDIA GPU (GTX 1650, driver 621.47) |
| CUDA inference | NOT TESTED — optional NVIDIA CUDA/cuDNN runtime was not installed |

The CPU recognition test confirmed the complete media decode-to-inference path. Transcription quality was not graded as a benchmark. CUDA device detection alone does not demonstrate CUDA inference.

## Distribution and licensing notes

- PyAV was removed from the Windows dependency set. The application invokes FFmpeg as a separate process and supplies its 16 kHz float32 waveform to Faster-Whisper.
- Qt 6.12.1, PySide6 Essentials 6.12.1 and Shiboken6 6.12.1 are shipped as dynamically loaded components. The Qt LGPL text and matching QtBase/PySide/Shiboken source archives are supplied in the Qt source bundle.
- FFmpeg's exact source commit, binary build configuration and builder provenance are supplied in the FFmpeg source bundle.
- **Remaining review:** the FFmpeg build includes separately licensed external libraries. Their licenses and notices must be checked against the exact shipped DLL inventory before unrestricted public redistribution. The FFmpeg top-level LGPL designation does not by itself settle every external library's license.
- Whisper model weights are not bundled. They are downloaded from pinned repositories; their model-card and weight license terms remain separate.
- CUDA/cuDNN are not bundled in the base Setup. They are downloaded only after the user explicitly accepts the NVIDIA terms.

## What testers should check

1. Install on a clean Windows 10/11 x64 computer with no Python installed.
2. Start with CPU transcription; test WAV, MP3, M4A, FLAC, OGG and common video containers.
3. Try several Whisper models and confirm that downloads are cached between runs.
4. On NVIDIA systems, verify optional CUDA/cuDNN setup after accepting NVIDIA terms, then confirm actual CUDA transcription (not just device detection).
5. Uninstall and verify that the application directory is removed while the model cache and user data remain.

This record documents tests performed on the build host. It does not replace testing on independent target machines.
