# Windows third-party notices

This file applies to the Windows distribution. Component versions and license identifiers are summarized in DEPENDENCY_LICENSES.md; the actual license texts shipped with the application take precedence.

## Faster-Whisper and CTranslate2

- Faster-Whisper 1.2.1 — MIT License. Its Windows package is patched by Windows/patches/patch_faster_whisper_no_pyav.py so the optional PyAV path decoder is not required. The application decodes user-selected media with the bundled FFmpeg executable and passes a NumPy waveform to Faster-Whisper.
- CTranslate2 4.4.0 — MIT License. The build applies the documented Windows compatibility patch in Windows/patches/ctranslate2_windows_compat.py.

## FFmpeg

- FFmpeg n9.1 shared build from FFmpeg-Builds (autobuild-2026-12-08-12-40) — GNU LGPL version 3 or later for the FFmpeg component. The exact build's LICENSE.txt is included at runtime/ffmpeg/LICENSE.txt. External components retain their own licenses and notices; see the pinned-source manifest inside the FFmpeg source bundle and the configure-level review in docs/FFMPEG-LICENSE-AUDIT.md.
- Build configuration disables libx264 and libx265, and does not enable the GPL or nonfree build options. The application executes FFmpeg as a separate process and does not link its DLLs into the Python application.
- Exact corresponding source bundle: kranval-audio-1.3.0-ffmpeg-source.zip (distributed next to the binary release).
- Archive SHA-256: 72de42f51f1010389e26b61e3691c322a8c04350065fabe1e8a26496e114c95d

## Qt for Python

- PySide6-Essentials and shiboken6 — Qt for Python; the package metadata declares LGPL-3.0-only OR GPL-2.0-only OR GPL-3.0-only. This distribution uses the dynamically linked Qt shared libraries included with PySide6. See the included component license material and the Qt for Python licensing information at https://doc.qt.io/qtforpython-6/licenses.html.
- The Windows release uses the LGPL option and includes dynamic Qt DLLs. Corresponding QtBase, PySide6 and Shiboken6 source archives are supplied in kranval-audio-1.3.0-qt-source.zip next to the binary release; see THIRD_PARTY_SOURCE_OFFER_WINDOWS.md. This notice is not legal advice.

## NVIDIA runtime

- CUDA/cuDNN components are not part of the base installer. They are downloaded from NVIDIA-published packages after the user explicitly accepts the applicable NVIDIA terms. The installed runtime records the downloaded wheel hashes and license materials under runtime/ThirdPartyNotices/.

## Model weights

- Whisper model weights are downloaded from the pinned repositories and revisions declared in Windows/backend.py. Their licenses and model-card terms are separate from the Python package licenses; review the model repository license and terms before redistribution. The application does not bundle model weights in the Windows installer.
