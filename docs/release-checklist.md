# kranval audio 1.1.0 release checklist

## Product and source

- [x] Product display name is kranval audio; bundle identifier remains com.kranval.audio-transcriber for update compatibility.
- [x] README and Gatekeeper guide in Russian and English.
- [x] MIT license for original application source.
- [x] Privacy, architecture and third-party notices updated for the embedded runtime.
- [x] CPython Build Standalone distribution license and CPython notices included.
- [x] FFmpeg 8.1.4 source, LGPL license and build configuration included for source redistribution.
- [x] Model weights and user media excluded from Git.

## Self-contained app bundle

- [x] CPython 3.12.16 is embedded in Contents/Resources/embedded-python.
- [x] Whisper, PyTorch, MLX 0.32.5, mlx-metal 0.32.5 and Qwen3-ASR 0.4.4 are embedded.
- [x] MLX dependencies are resolved for macOS 14 / Apple Silicon even when building on a newer macOS release.
- [x] AVFoundation is the primary decoder; bundled FFmpeg 8.1.4 is the fallback for formats macOS cannot decode.
- [x] FFmpeg is built from official source for macOS 14+ arm64 with GPL, nonfree and version3 components disabled.
- [x] Model management and transcription launch the embedded Python directly.
- [x] DMG contains only kranval audio.app and an Applications shortcut; no command-line installer.
- [x] App contains CPython, model runtime packages, AVFoundation integration and FFmpeg helper; no user-installed runtimes.
- [ ] Measure compressed DMG size and test the complete app after moving it to Applications.
- [ ] Test installation and launch on a clean macOS 14 Apple Silicon Mac with no prior Python, Homebrew or FFmpeg.
- [ ] Test Whisper and Qwen downloads, cancellation, and real transcriptions on a clean Mac.
- [ ] Check long audio/video files, Unicode paths, and large output files.

## Quality and supply chain

- [x] Unit tests cover WAV normalization and both in-memory ASR engine call paths.
- [ ] Native AVFoundation path and FFmpeg fallback tested with WAV, MP3, MP4, FLAC, OGG/Opus and MKV samples.
- [x] Embedded Python import smoke test confirms Whisper, PyTorch, MLX Metal and Qwen3-ASR.
- [ ] Run pip-audit and verify CycloneDX SBOM includes embedded CPython and FFmpeg components.
- [ ] Verify DMG with hdiutil, app signature with codesign, and published SHA256 checksums.

## Apple distribution

- [x] Build script supports Developer ID signing with Hardened Runtime.
- [x] Signed release workflow is prepared for optional Apple notarization.
- [ ] Configure Developer ID and Apple notarization secrets before producing a notarized release.

## GitHub release

- [ ] Commit and push kranval audio 1.1.0 source changes.
- [ ] Push tag unsigned-v1.1.0 to trigger the unsigned workflow.
- [ ] Verify GitHub Actions and all release assets.
- [ ] Download the DMG from GitHub Releases and verify it on a clean Mac.
