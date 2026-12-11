# Windows source-code offer — kranval audio 1.3.0

This file accompanies the Windows test candidate. Corresponding source archives are intended to be distributed as separate assets of the same GitHub release.

## Qt / PySide6 / Shiboken

Asset: `kranval-audio-1.3.0-qt-source.zip`

SHA-256: `66b1af930c26d6a43f6ca12124acdf41cb01217e83508d9dd7b45fb45028bd97`

The archive contains corresponding source packages for QtBase 6.12.1 and Qt for Python 6.12.1 (PySide6 and Shiboken6), plus the LGPL-3.0-only license text and per-archive SHA-256 values.

The application uses dynamically loaded Qt libraries; Qt is not statically linked into the application. Runtime Qt DLLs are located under `python/Lib/site-packages/PySide6/`, and platform plugins are under `python/Lib/site-packages/PySide6/plugins/platforms/`. The source archive includes the upstream build files and source trees required to inspect and rebuild the corresponding Qt/PySide components. A recipient may replace the Qt shared libraries with compatible modified versions, subject to the applicable LGPL terms.

## FFmpeg

Asset: `kranval-audio-1.3.0-ffmpeg-source.zip`

SHA-256: `5db4ac32578fd624e3fa5e47caf8316be93924f3d214dd583e4e45e67c7e7d43`

The archive contains the exact FFmpeg source snapshot at commit `f808c539ae0d367d5f5a484d06741108ae4ab51f`, the FFmpeg-Builds recipe archive for `autobuild-2026-12-08-12-40`, configure output captured from the shipped executable, and source repository/revision references from the builder scripts.

The FFmpeg shared runtime reports its component license as LGPL version 3 or later. The FFmpeg build does not enable GPL or nonfree options; libx264 and libx265 are disabled. The archive documents external components used by the build. Each external library's own license and notice must be assessed separately.

## Verification

The hashes above identify the exact source bundles prepared for this candidate. The final `SHA256SUMS.txt` asset lists the installer, source bundles and supporting documents.

This document describes the source materials prepared for the candidate and is not legal advice. The license terms of each component govern its distribution and use.
