# Windows 1.3.0 release candidate — verification record

Build date: 2026-12-12
Target: Windows 10/11 x64
Status: test candidate; do not merge to `main` or publish as an unrestricted final release yet.

## Final installer

| Artifact | Size | SHA-256 |
|---|---:|---|
| `kranval-audio-1.3.0-windows-x64-setup.exe` | 132,563,563 bytes | `37630a6027f9cf86e8880a5ae87bb8fe2e025c658ff6017d9bb52b7d85213d78` |
| `kranval-audio-1.3.0-ffmpeg-license-notices.zip` | 353,282 bytes | `c75af4adf8a855ef0ba98d97e80178b4ea85d5a18c8612d8afe58f2d1afd7e3e` |
| `kranval-audio-1.3.0-qt-source.zip` | 69,778,635 bytes | `66b1af930c26d6a43f6ca12124acdf41cb01217e83508d9dd7b45fb45028bd97` |
| `kranval-audio-1.3.0-ffmpeg-source.zip` | 18,344,427 bytes | `5db4ac32578fd624e3fa5e47caf8316be93924f3d214dd583e4e45e67c7e7d43` |

The installer is unsigned. SmartScreen may show an unknown-publisher warning. Verify its SHA-256 before running it.

## Reproducible build inputs

- Embedded CPython 3.12.16 archive size and SHA-256 are pinned and verified by `Windows/build.ps1`.
- FFmpeg-Builds tag `autobuild-2026-12-08-12-40`, Windows x64 `lgpl-shared`, FFmpeg `n9.1-15-gf808c539ae`, source commit `f808c539ae0d367d5f5a484d06741108ae4ab51f`.
- FFmpeg archive size: 82,801,119 bytes; SHA-256 `72de42f51f1010389e26b61e3691c322a8c04350065fabe1e8a26496e114c95d`.
- Runtime and build requirements have separate pinned lock files with SHA-256 hashes. PyAV is intentionally omitted: our FFmpeg-backed path sends NumPy waveforms to Faster-Whisper and the optional path decoder patch is tested.
- CTranslate2 4.4.0 Windows compatibility patch and Faster-Whisper 1.2.1 no-PyAV patch are sourced against the exact upstream wheels and covered by tests.

## Test results on build host

| Check | Result |
|---|---|
| Unit/regression suite | 48/48 PASS |
| Python compileall (`Windows`, `Backend`, `tests`) | PASS |
| PowerShell parser (`Windows/build.ps1`) | PASS |
| `git diff --check` | PASS |
| Full Windows build | PASS, exit code 0 |
| FFmpeg archive hash validation | PASS |
| GUI launch and close | PASS |
| CPU Whisper Base inference in build tree | PASS |
| CUDA Whisper Base inference in build tree | PASS — GTX 1650, driver 621.47, CUDA explicitly selected, no CPU fallback |
| Final Setup compile | PASS |
| Separate smoke Setup compile | PASS |
| Isolated install of smoke Setup | PASS |
| Installed FFmpeg notice package | PASS — all 115 files, 984,752 bytes |
| Installed GUI launch and close | PASS |
| Installed CPU inference | PASS |
| Installed CUDA inference | PASS — backend reports NVIDIA GPU |
| Isolated uninstall | PASS — application directory removed, model cache preserved |

Inference checks used a short synthetic Russian speech sample; they validate operation, not transcription accuracy. Independent Windows/NVIDIA target computers have not been tested.

## Runtime contents and size

- Staging installation: 3,923 files, 491,523,512 bytes before Inno Setup compression.
- Embedded CPython: 3.12.16.
- Faster-Whisper: 1.2.1; CTranslate2: 4.4.0; NumPy: 2.5.5.
- PyAV package and `av-*.dist-info`: absent.
- `ffplay.exe`: absent; `ffmpeg.exe`, `ffprobe.exe` and the required FFmpeg DLL family are present.
- FFmpeg notices installed at `ThirdPartyLicenses/FFmpeg/`: 115 files, 984,752 bytes, including the component matrix, exact configure output, source-reference pins and patent notices.
- Qt LGPL-3.0-only and FFmpeg's own LICENSE are included alongside the FFmpeg component package.
- Model weights are not bundled. CUDA/cuDNN DLLs are not included in the base Setup and are downloaded only after the user accepts NVIDIA terms.

## FFmpeg licensing and patent review

The FFmpeg executable identifies GNU LGPL version 3 or later. The exact build configuration contains `--enable-version3`, no `--enable-gpl` or `--enable-nonfree`, and disables x264/x265. The builder uses `--pkg-config-flags=--static`; PE import-table inspection found the FFmpeg DLL family and Windows system libraries, but this alone does not provide a complete object-level static-link SBOM.

The installer now carries upstream license/copyright notices and available patent documents for the source references selected by the enabled configure options. The matrix contains 88 source-reference rows and distinguishes build-time headers/helpers from configured external-library sources. Root license documents may not expose all per-file exceptions, nested source notices or generated code.

Patent questions remain separate from copyright licensing. The notice package includes AOMedia Patent License 1.0 material, libvpx's patent notice and libjxl's patent grant. It does not establish a general patent clearance for LCEVC, HEVC/VVC, AVS3/APV or source-built OpenH264; AMD AMF expressly does not grant codec-standard patent rights. The Opus source notice points to IETF IPR statements whose scope has not been independently adjudicated. These are unresolved legal-review items, not a finding of infringement. This audit is technical provenance, not legal advice or patent clearance. See [FFmpeg license audit](FFMPEG-LICENSE-AUDIT.md) and `Windows/ffmpeg-third-party-licenses/README.md`.

## Release decision

The Windows installer and its notice package have passed build-host installation, UI, CPU and CUDA smoke tests. Keep the GitHub release in draft until independent target-machine testing and a legal review of the remaining codec-patent questions are completed. Do not merge this candidate into `main` or describe it as patent-free or fully patent-cleared.

## macOS preservation

Windows work is isolated under `Windows/` and Windows-specific tests. `Backend/` remains the shared/macOS implementation; this Windows candidate build does not replace the published macOS 1.1.0 artifact. The macOS installed app and Whisper Base smoke-test results from the preceding audit remain as previously recorded; no new macOS build was performed in this Windows release pass.
