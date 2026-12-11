# Windows 1.3.0 release candidate — verification record

Build date: 2026-12-11
Target: Windows 10/11 x64
Status: test candidate; not yet approved as a final public release.

## Artifacts

| Artifact | Size | SHA-256 |
|---|---:|---|
| kranval-audio-1.3.0-windows-x64-setup.exe | 142782480 bytes | 863e549e0137eb821bca2dc342f76d41cdc74f633090c799861965861672cee5 |
| kranval-audio-1.3.0-qt-source.zip | 69,778,635 bytes | 66b1af930c26d6a43f6ca12124acdf41cb01217e83508d9dd7b45fb45028bd97 |
| kranval-audio-1.3.0-ffmpeg-source.zip | 18,344,427 bytes | 5db4ac32578fd624e3fa5e47caf8316be93924f3d214dd583e4e45e67c7e7d43 |

The Setup is unsigned. Windows SmartScreen may show an unknown-publisher warning. Verify its SHA-256 before running it.

## Verified on the build host

| Check | Result |
|---|---|
| Python compilation: backend and patch scripts | PASS |
| PowerShell parser: Windows/build.ps1 | PASS |
| Unit/regression suite | PASS — 40/40, including GPU runtime and Windows backend regression tests |
| Backend separation | PASS — macOS backend and model manager remain under `Backend/`; Windows uses `Windows/backend.py` and `Windows/model_manager.py` |
| macOS app runtime | PASS — installed app launched on Apple Silicon M1 and displayed its window; 11/11 shared-backend tests passed; actual Whisper Base inference completed with the embedded CPython 3.12.16 runtime |
| Faster-Whisper no-PyAV patch | PASS — import and metadata smoke test |
| PyAV absence in embedded runtime | PASS — no av package or dist-info |
| FFmpeg profile | PASS — LGPL v3 build; GPL/nonfree options absent; x264/x265 disabled |
| FFmpeg archive SHA-256 | PASS — pinned archive verified by build script |
| Real media decoding | PASS — WAV, MP3, M4A/AAC, FLAC, OGG/Opus, WebM/Opus, MP4, AVI, WMA and MOV |
| Minimal Qt runtime / MainWindow smoke | PASS — window created; 5 model choices and 3 language choices |
| Embedded runtime smoke | PASS — CPython 3.12.16, Faster-Whisper 1.2.1, CTranslate2 4.4.0 |
| Installed launcher | PASS — opened visible kranval audio window |
| Real CPU inference | PASS — local Windows SAPI speech WAV processed through FFmpeg and Whisper Base |
| Silent install | PASS — Inno Setup completed in isolated temporary directory |
| Uninstall | PASS — all app files and __pycache__ removed; model cache and user download folder preserved |
| CUDA device visibility | PASS — CTranslate2 detected one NVIDIA GPU (GTX 1650, driver 621.47) |
| CUDA inference | PASS — actual Faster-Whisper Base inference on GTX 1650 with CTranslate2 4.4.0 and CUDA/cuDNN; no CPU fallback |

The CPU recognition test confirmed the complete Windows decode-to-inference path. A separate GPU run completed successfully on the GTX 1650; the short synthetic-speech transcript was not used as an accuracy benchmark. The macOS installed app also completed a real Whisper Base inference on Apple Silicon. Qwen3-ASR inference was not run on the validation Mac because its model weights were not cached; the Qwen path remains covered by unit tests only.

## Distribution and licensing notes

- PyAV was removed from the Windows dependency set. The application invokes FFmpeg as a separate process and supplies its 16 kHz float32 waveform to Faster-Whisper.
- Qt 6.12.1, PySide6 Essentials 6.12.1 and Shiboken6 6.12.1 are shipped as dynamically loaded components. The Qt LGPL text and matching QtBase/PySide/Shiboken source archives are supplied in the Qt source bundle.
- FFmpeg's exact source commit, binary build configuration and builder provenance are supplied in the FFmpeg source bundle.
- The FFmpeg build statically incorporates external libraries into its shared FFmpeg DLLs. Configure-level checks found no GPL/nonfree flags and confirmed the special LGPL-3 / Apache-2.0 cases use `--enable-version3`; individual license texts and notices are still being collected. Do not treat this as full legal clearance. See [FFmpeg license audit](FFMPEG-LICENSE-AUDIT.md).
- Whisper model weights are not bundled. They are downloaded from pinned repositories; their model-card and weight license terms remain separate.
- CUDA/cuDNN are not bundled in the base Setup. They are downloaded only after the user explicitly accepts the NVIDIA terms.

## Suggested tester focus

1. Install on a clean Windows 10/11 x64 machine with no Python installed.
2. First run on CPU; test WAV, MP3, M4A, FLAC, OGG and common video containers.
3. Try several Whisper models and confirm that downloads are cached between runs.
4. On an independent NVIDIA system, repeat the optional CUDA/cuDNN setup and actual GPU transcription test; the GTX 1650 build-host test has passed.

6. Uninstall and verify that the application directory is removed while the model cache and user data remain.

This record documents tests performed on the build host. It does not replace testing on independent target machines.

## Re-verification after restoring the NVIDIA runtime source

- The corrected `Windows/gpu_runtime.py` was recovered byte-for-byte from the installed Windows validation copy (SHA-256 `9efdfd5b9c7c8c731fab2e92b714b61bef2d01cbd2f6a49b36d85079026c03c8`). It downloads pinned NVIDIA-published cuBLAS/cuDNN wheels, validates their SHA-256 values, extracts only required DLLs, records license metadata, and requires explicit NVIDIA EULA acceptance.
- The UI passes the same `--nvidia-eula-accepted` CLI flag enforced by the runtime. Two regression tests protect this contract.
- Full suite after recovery: 40/40 passed. Python compileall, PowerShell parser, and `git diff --check` passed.
- The installed application launched and closed normally. Its backend decoded a synthetic Russian WAV with bundled FFmpeg and completed Faster-Whisper Base inference on GTX 1650 / driver 621.47 / CTranslate2 4.4.0 with CUDA explicitly selected and no CPU fallback. This is a smoke test, not an accuracy benchmark.

## Rebuild status

A new Windows installer has **not** been built from the recovered source tree. The clean worktree lacks the build lock expected by `Windows/build.ps1` (`Windows/build-requirements.lock.txt`, installed with `--require-hashes`) and the prepared, hash-pinned FFmpeg runtime archive/extracted input required by that script. The existing installed validation copy is evidence for runtime behavior, not a substitute for those reproducible build inputs. Keep the GitHub release in draft and do not treat its existing installer as rebuilt from this correction.
