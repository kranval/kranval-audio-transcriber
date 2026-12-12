# kranval audio 1.3.0 — Windows x64 test candidate

## What's included

- Embedded CPython 3.12.16.
- Faster-Whisper 1.2.1, CTranslate2 4.4.0 and NumPy 2.5.5.
- PyAV is intentionally excluded. FFmpeg 9.1 decodes audio to 16 kHz mono float32 PCM and the waveform is passed to Faster-Whisper as a NumPy array.
- Reduced Qt 6.12.1 runtime with the widgets and Windows platform plugin used by the app.
- Whisper model weights are not bundled; they are downloaded separately.
- CUDA/cuDNN are not bundled in the base Setup. The optional NVIDIA runtime is downloaded only after the user accepts NVIDIA terms.
- The complete FFmpeg source-reference notice package is installed under `ThirdPartyLicenses/FFmpeg/` (115 notice/provenance files, including its component matrix and patent notices).

## Build-host verification

| Check | Result |
|---|---|
| Unit/regression suite | 48/48 PASS |
| Python compileall (`Windows`, `Backend`, `tests`) | PASS |
| PowerShell parser (`Windows/build.ps1`) | PASS |
| `git diff --check` | PASS |
| Windows build from pinned, hash-verified inputs | PASS |
| FFmpeg archive size and SHA-256 validation | PASS |
| CTranslate2 and Faster-Whisper compatibility patches | PASS; output matches the previously validated install |
| No-PyAV runtime | PASS; no `av` package or dist-info |
| FFmpeg runtime pruning | PASS; no `ffplay.exe` |
| App UI launch / close | PASS |
| CPU Whisper Base transcription | PASS |
| NVIDIA GPU Whisper Base transcription | PASS — GTX 1650, driver 621.47, CUDA explicitly selected, no CPU fallback |
| Inno Setup compilation | PASS |
| Isolated silent installation | PASS |
| FFmpeg notices after installation | PASS — all 115 files present |
| Installed UI launch / close | PASS |
| Installed CPU inference | PASS |
| Installed CUDA inference | PASS — backend reports NVIDIA GPU |
| Isolated uninstall | PASS — application folder removed, model cache preserved |

Inference checks used a short synthetic Russian speech sample. They validate the decode-to-inference and GPU execution paths, not transcription accuracy. Independent Windows/NVIDIA hardware has not been tested.

## Final installer artifact

| Artifact | Size | SHA-256 |
|---|---:|---|
| `kranval-audio-1.3.0-windows-x64-setup.exe` | 132,563,563 bytes | `37630a6027f9cf86e8880a5ae87bb8fe2e025c658ff6017d9bb52b7d85213d78` |
| `kranval-audio-1.3.0-ffmpeg-license-notices.zip` | 353,282 bytes | `c75af4adf8a855ef0ba98d97e80178b4ea85d5a18c8612d8afe58f2d1afd7e3e` |
| `kranval-audio-1.3.0-qt-source.zip` | 69,778,635 bytes | `66b1af930c26d6a43f6ca12124acdf41cb01217e83508d9dd7b45fb45028bd97` |
| `kranval-audio-1.3.0-ffmpeg-source.zip` | 18,344,427 bytes | `5db4ac32578fd624e3fa5e47caf8316be93924f3d214dd583e4e45e67c7e7d43` |

The Setup is unsigned. Windows SmartScreen may show an unknown-publisher warning. Verify its SHA-256 against `SHA256SUMS.txt` before running it.

## FFmpeg licensing and distribution boundary

The FFmpeg build reports LGPL-3-or-later, uses `--enable-version3`, and does not enable GPL or nonfree build options; x264/x265 are disabled. The installer carries collected upstream copyright/license notices, exact configure output, pinned source-reference manifest, component matrix and available patent notices in `ThirdPartyLicenses/FFmpeg/`. The same 115-file notice set is available as a separate ZIP asset.

This is a technical source-provenance and notice package, not a byte-level SBOM or a legal opinion. The exact static-link closure, file-level exceptions and all codec patent rights are not fully established. LCEVC, HEVC/VVC, AVS3/APV, source-built OpenH264 and AMD AMF have additional patent considerations; the AOMedia patent notice does not cover every codec. Do not describe the FFmpeg bundle as patent-free or fully patent-cleared. See [FFmpeg license audit](FFMPEG-LICENSE-AUDIT.md) and the installed `ThirdPartyLicenses/FFmpeg/README.md`.

## Release status

This remains a **test candidate**. The build, installer and notices passed on the build host, but independent target-machine testing and legal review of unresolved codec-patent questions remain. Keep the GitHub release in draft; do not merge this candidate into `main` or publish it as an unrestricted final release yet.
