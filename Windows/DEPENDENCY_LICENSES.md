# Windows dependency license inventory

This inventory applies to the Windows 1.3.0 test candidate. Package metadata is not a substitute for checking every native DLL. Unknown or ambiguous licenses are deliberately identified rather than guessed.

## Python runtime

- CPython 3.12.16 — Python Software Foundation License; the embedded runtime's license file is supplied in the runtime package.
- Faster-Whisper 1.2.1 — MIT.
- CTranslate2 4.4.0 — MIT.
- NumPy and the remaining Python packages are listed in the attached CycloneDX SBOM. When package metadata does not provide a usable license expression, the SBOM marks it as NOASSERTION.

PyAV is not included in the Windows runtime.

## Native media runtime

- FFmpeg n9.1 shared build from FFmpeg-Builds, autobuild-2026-12-08-12-40. FFmpeg reports LGPL version 3 or later; the matching license text is shipped with the application.
- FFmpeg is executed as a separate process and produces mono 16 kHz float32 PCM.
- The build configuration disables libx264 and libx265 and does not enable FFmpeg GPL/nonfree build options.
- The exact FFmpeg source commit, build recipe archive, configure output and upstream source references are supplied in the FFmpeg source bundle.
- Important: the FFmpeg build includes external libraries with separate licenses. Their exact DLL inventory and licenses/notices still need individual verification before unrestricted public redistribution. Do not infer the license of every native library from FFmpeg's own LGPL notice.

## Qt for Python

- QtBase 6.12.1, PySide6 Essentials 6.12.1 and Shiboken6 6.12.1 are dynamically loaded components.
- PySide6 Essentials and Shiboken6 metadata declare LGPL-3.0-only OR GPL-2.0-only OR GPL-3.0-only.
- The application contains the LGPL-3.0-only text and supplies matching QtBase/PySide6/Shiboken source archives in the separate Qt source bundle.
- See THIRD_PARTY_SOURCE_OFFER_WINDOWS.md.

## NVIDIA

CUDA/cuDNN runtime components are not part of the base installer. They are downloaded from NVIDIA-published packages only after explicit user acceptance of the applicable NVIDIA terms. The downloaded package hashes and license materials are retained with the runtime.

## Whisper model weights

Model weights are not part of the installer. They are fetched from pinned repositories. Model-card and weights terms are separate from the Python package licenses and should be reviewed for the model selected by the user.

## Project license

The kranval audio source code is MIT-licensed. Third-party components retain their own licenses.
