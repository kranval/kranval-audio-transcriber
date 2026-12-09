# Public release checklist

## Source and repository

- [x] Stable application name, bundle identifier, and macOS icon.
- [x] README in Russian and English.
- [x] MIT license for original kranval source code.
- [x] Privacy notice and third-party notices.
- [x] Model weights and user media excluded from Git.
- [x] CI source checks, unit tests, dependency audit, and Dependabot updates.
- [ ] Create public GitHub repository kranval/kranval-audio-transcriber.
- [ ] Commit and push the release source.
- [ ] Confirm the public repository page and issue templates.

## Runtime installation

- [x] Release DMG layout includes app, Applications shortcut, README, license, and third-party notices.
- [x] Installer checks Apple Silicon and macOS 14+, installs Homebrew Python 3.12 and FFmpeg, and prepares the Python environment.
- [x] Clean Python 3.12 install tested with a locked macOS arm64 dependency set; Whisper is built with a compatibility shim and setuptools 84.2.1.
- [x] pip-audit reports no known vulnerabilities in the locked runtime dependencies.
- [x] Release script generates a CycloneDX 1.4 SBOM and SHA256 checksums.
- [x] Qwen models are pinned to immutable Hugging Face commits and loaded from the exact local snapshot.
- [ ] Test installation on a clean Apple Silicon Mac with no previous kranval/AudioText folders or model caches.
- [ ] Test both Whisper and Qwen model download and transcription on a clean Mac.
- [ ] Check long audio/video files, Unicode paths, and large output files.

## Apple distribution

- [x] Build script supports Developer ID signing with Hardened Runtime and secure timestamp.
- [x] Release script submits the app and DMG to Apple's notary service and staples tickets.
- [ ] Enroll in the Apple Developer Program if not already enrolled.
- [ ] Create and install a Developer ID Application certificate.
- [ ] Create a notarization credential profile or App Store Connect API key.
- [ ] Run Scripts/release.sh and validate with spctl and stapler.
- [ ] Confirm Gatekeeper launch on a clean Mac.

## First public unsigned GitHub release

- [x] Bilingual Gatekeeper and installation guide prepared.
- [x] Dedicated unsigned release script audits dependencies, generates CycloneDX SBOM, builds the DMG and creates SHA256 checksums.
- [x] Tag-triggered unsigned workflow prepared (`unsigned-v<version>`); no Apple Developer ID secrets are required.
- [ ] Push the main branch and tag `unsigned-v1.0.0`.
- [ ] Verify the GitHub Actions run and public Release assets.
- [ ] Download the DMG on a clean Apple Silicon Mac and verify installation steps.

## Future signed GitHub release

- [x] Tag-triggered Developer ID/notarization workflow prepared.
- [ ] Configure GitHub Actions secrets for Developer ID signing and Apple notarization.
- [ ] After Developer ID secrets are configured, push the matching signed version tag.
- [ ] Publish DMG, CycloneDX SBOM, and SHA256SUMS on GitHub Releases.
- [ ] Verify download, SHA-256, install, and launch instructions.

## Remaining release limitations

The current machine has only an Apple Development signing identity, not a Developer ID Application identity. A successful public notarized release cannot be produced until a Developer ID certificate and valid notary credentials are configured. The package also depends on user-installed Homebrew Python and FFmpeg; this is documented and handled by the included installer, but it is not a self-contained offline installer.
