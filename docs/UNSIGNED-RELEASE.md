## kranval 1.0.0 — unsigned macOS preview

This is the first public macOS build of kranval. The DMG is ad-hoc signed and **not notarized by Apple**. Gatekeeper may block the first launch until you approve kranval once in **System Settings → Privacy & Security → Open Anyway**. Do not disable Gatekeeper globally.

- **Platform:** Apple Silicon (M1 or newer), macOS 14+
- **Installation:** bilingual [installation guide](https://github.com/kranval/kranval-audio-transcriber/blob/main/docs/INSTALL.md)
- **Dependencies:** Homebrew Python 3.12, FFmpeg and pinned Python packages; use `Install dependencies.command` from the DMG
- **Models:** downloaded separately from the app; model files are not included in the DMG
- **Privacy:** media transcription is performed locally after model download

Download the DMG, CycloneDX SBOM and `SHA256SUMS.txt` from the assets below. Verify the checksum before installing if desired.
