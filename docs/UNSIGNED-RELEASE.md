## kranval audio 1.1.0 — self-contained unsigned macOS preview

This release packages CPython, Whisper, PyTorch, MLX, Qwen3-ASR and FFmpeg 8.1.4 inside the app bundle. AVFoundation is tried first; bundled FFmpeg is an automatic fallback for formats macOS cannot decode. No separate Python, Homebrew, FFmpeg or shell installer is required.

The DMG is ad-hoc signed and **not notarized by Apple**. Gatekeeper may block the first launch until you approve kranval audio once in **System Settings → Privacy & Security → Open Anyway**. Do not disable Gatekeeper globally.

- **Platform:** Apple Silicon (M1 or newer), macOS 14+
- **App:** kranval audio.app — drag to Applications and launch
- **Models:** downloaded separately from the app; model files are not included in the DMG
- **Privacy:** media transcription is performed locally after model download
- **Installation:** bilingual installation and Gatekeeper guide in docs/INSTALL.md

Download the DMG, CycloneDX SBOM and SHA256SUMS.txt from the assets below. Verify the checksum before installing if desired.
