# Windows source-code offer — kranval audio 1.3.0

This file accompanies the Windows 1.3.0 test-candidate binary. Source archives and the notice package are prepared as separate assets so recipients can retrieve the corresponding sources and licensing material independently of the Setup installer.

## Qt / PySide6 / Shiboken

Asset: `kranval-audio-1.3.0-qt-source.zip`
SHA-256: `66b1af930c26d6a43f6ca12124acdf41cb01217e83508d9dd7b45fb45028bd97`

The archive contains corresponding source packages for QtBase 6.12.1 and Qt for Python 6.12.1 (PySide6 and Shiboken6), plus the LGPL-3.0-only text and per-archive SHA-256 values.

The application uses dynamically loaded Qt libraries, not a static Qt build. Runtime Qt DLLs are located under `python/Lib/site-packages/PySide6/`; the Windows platform plugin is under `python/Lib/site-packages/PySide6/plugins/platforms/`. The source archive includes upstream source/build materials to inspect and rebuild the corresponding Qt/PySide components. A recipient may replace the Qt shared libraries with compatible modified versions, subject to the applicable LGPL terms.

## FFmpeg source

Asset: `kranval-audio-1.3.0-ffmpeg-source.zip`
SHA-256: `5db4ac32578fd624e3fa5e47caf8316be93924f3d214dd583e4e45e67c7e7d43`

The archive contains the exact FFmpeg source snapshot at commit `f808c539ae0d367d5f5a484d06741108ae4ab51f`, the FFmpeg-Builds recipe archive for `autobuild-2026-12-08-12-40`, configure output captured from the shipped executable, and a machine-readable list of external source repositories and pinned revisions used by the build scripts.

The FFmpeg shared runtime reports LGPL-3.0-or-later. Configure output contains `--enable-version3`, no `--enable-gpl` or `--enable-nonfree`, and disables x264/x265.

## FFmpeg component license and patent notices

Asset: `kranval-audio-1.3.0-ffmpeg-license-notices.zip`
SHA-256: `c75af4adf8a855ef0ba98d97e80178b4ea85d5a18c8612d8afe58f2d1afd7e3e`

The archive contains the 115-file third-party notice package shipped inside the installer at `ThirdPartyLicenses/FFmpeg/`. It includes upstream copyright/license notices, a component matrix mapped to 88 pinned source-reference rows, exact configure output, source-reference metadata, AOMedia/libvpx/libjxl patent notices and a README explaining the review boundary. The notice package is technical provenance and license material, not a byte-level SBOM or a legal opinion.

## Verification

The four release assets and exact hashes are listed in `dist/release-assets/SHA256SUMS.txt`. That file is intended to accompany the installer and source/notice archives. Verify the archive and installer hashes before use.

This source offer describes the source materials prepared for this build; it is not legal advice. Each component's own license and notice obligations govern its use. Codec patent coverage is not fully established for every codec in the FFmpeg configuration. In particular, LCEVC, HEVC/VVC, AVS3/APV, source-built OpenH264 and AMD AMF have additional patent considerations. Do not treat this source offer as a statement of patent non-infringement or as a complete patent clearance.
