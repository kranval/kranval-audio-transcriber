# Windows third-party notices

This notice applies to the Windows distribution. Component versions and license identifiers are summarized in `Windows/DEPENDENCY_LICENSES.md`. Each third-party component retains its own license; this file is not a substitute for the license text shipped with that component.

## Faster-Whisper and CTranslate2

- Faster-Whisper 1.2.1 — MIT License. The Windows build applies a small patch to make Faster-Whisper's optional PyAV path decoder unnecessary. The app decodes media with the bundled FFmpeg executable and passes a NumPy waveform to Faster-Whisper.
- CTranslate2 4.4.0 — MIT License.
- PyAV is not included in the Windows runtime.

## FFmpeg

- FFmpeg n9.1 shared build from FFmpeg-Builds (autobuild-2026-12-08-12-40). The FFmpeg component reports GNU LGPL version 3 or later; the exact build's `LICENSE.txt` is included in `runtime/ffmpeg/LICENSE.txt`.
- Build configuration disables libx264 and libx265 and does not enable the FFmpeg GPL or nonfree build options. The application executes FFmpeg as a separate process.
- Exact FFmpeg source and builder provenance are supplied in `kranval-audio-1.3.0-ffmpeg-source.zip`.
- The FFmpeg binary also includes external libraries. Each DLL's corresponding project/license/notice must be checked independently before unrestricted public redistribution. Do not infer the licenses of all bundled DLLs from FFmpeg's top-level LGPL notice alone.

## Qt for Python

- QtBase 6.12.1, PySide6 Essentials 6.12.1 and Shiboken6 6.12.1 are shipped as dynamically loaded components.
- PySide6 Essentials and Shiboken6 metadata declare LGPL-3.0-only OR GPL-2.0-only OR GPL-3.0-only.
- The LGPL-3.0-only license text is included in the application under `ThirdPartyLicenses/LGPL-3.0-only.txt`.
- Matching QtBase, PySide6 and Shiboken6 source archives are supplied in `kranval-audio-1.3.0-qt-source.zip`. See `THIRD_PARTY_SOURCE_OFFER_WINDOWS.md`.

## NVIDIA runtime

CUDA/cuDNN components are not part of the base installer. They are downloaded from NVIDIA-published packages only after the user explicitly accepts the applicable NVIDIA terms. The installed runtime records the downloaded package hashes and license materials.

## Model weights

Whisper model weights are downloaded from the pinned repositories and revisions declared in the backend/model manager. Model repository licenses and model-card terms are separate from the Python package licenses. The application installer does not bundle model weights.

## Project license

The kranval audio source code is distributed under the MIT License. This does not change the separate licenses of third-party dependencies, native libraries or model weights.
