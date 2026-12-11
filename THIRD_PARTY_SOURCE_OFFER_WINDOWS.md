# Windows source-code offer — kranval audio 1.3.0

This file accompanies the Windows binary distribution. Source archives are distributed as separate assets of the same GitHub release so users can obtain them without downloading the application installer again.

## Qt / PySide6 / Shiboken

Asset: kranval-audio-1.3.0-qt-source.zip

SHA-256: 66b1af930c26d6a43f6ca12124acdf41cb01217e83508d9dd7b45fb45028bd97

The archive contains the corresponding source packages for QtBase 6.12.1 and Qt for Python 6.12.1 (PySide6 and Shiboken6), plus the LGPL-3.0-only license text and per-archive SHA-256 values.

The application uses dynamically loaded Qt libraries, not a static Qt build. The runtime Qt DLLs are located under python/Lib/site-packages/PySide6/ and the Windows platform plugin is under python/Lib/site-packages/PySide6/plugins/platforms/. The source archive includes the upstream build files and source required to inspect and rebuild the corresponding Qt/PySide components. A recipient may replace the Qt shared libraries with compatible modified versions, subject to the applicable LGPL terms.

## FFmpeg

Asset: kranval-audio-1.3.0-ffmpeg-source.zip

SHA-256: 5db4ac32578fd624e3fa5e47caf8316be93924f3d214dd583e4e45e67c7e7d43

The archive contains the exact FFmpeg source snapshot at commit f808c539ae0d367d5f5a484d06741108ae4ab51f, the FFmpeg-Builds build recipe archive for autobuild-2026-12-08-12-40, the configure output captured from the shipped executable, and a machine-readable list of external source repositories and pinned revisions used by the build scripts.

The FFmpeg shared runtime is distributed under LGPL-3.0-or-later, as confirmed by its own LICENSE.txt and ffmpeg -L output. The exact configure output contains --enable-version3, no --enable-gpl or --enable-nonfree, and explicitly disables GPL-only libraries including x264 and x265. The builder archive and source-reference manifest identify external source repositories and revisions; for LAME, the builder script pins SVN revision 7153. Each external component retains its own license and notice obligations. See docs/FFMPEG-LICENSE-AUDIT.md; this source offer is not a legal certification.

## Verification

The source asset hashes above are generated from the exact archives used for the release. SHA256SUMS.txt will be supplied as a release asset alongside the installer and source archives.

This source offer describes the exact source materials prepared for this build; it is not legal advice. License terms of each component govern its use and redistribution.
