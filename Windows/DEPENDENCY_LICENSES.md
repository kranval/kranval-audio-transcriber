# Windows runtime dependency and license manifest

Generated from the embedded CPython 3.12.16 runtime used by the Windows build.
Package names, versions, license expressions and license-file declarations are read from each wheel's installed dist-info metadata.
This manifest is package-metadata evidence, not a legal opinion and not a substitute for checking licenses of bundled native DLLs.

| Package | Version | License metadata | License files declared by wheel |
|---|---:|---|---|
| anyio | 4.16.0 | MIT | LICENSE |
| click | 8.5.1 | BSD-3-Clause | LICENSE.txt |
| colorama | 0.4.6 | BSD License | LICENSE.txt |
| ctranslate2 | 4.4.0 | MIT | Not declared |
| faster-whisper | 1.2.1 | MIT | LICENSE |
| filelock | 4.5.0 | MIT | LICENSE |
| flatbuffers | 25.12.19 | Apache 2.0 | Not declared |
| fsspec | 2026.9.0 | BSD-3-Clause | LICENSE |
| h11 | 0.16.0 | MIT | LICENSE.txt |
| hf-xet | 1.8.2 | Apache-2.0 | LICENSE |
| httpcore2 | 2.18.1 | BSD-3-Clause | LICENSE.md |
| httpx2 | 2.18.1 | BSD-3-Clause | LICENSE.md |
| huggingface_hub | 2.6.0 | Apache-2.0 | LICENSE |
| idna | 3.22 | BSD-3-Clause | LICENSE.md |
| numpy | 2.5.5 | BSD-3-Clause AND 0BSD AND MIT AND Zlib AND CC0-1.0 | LICENSE.txt, numpy/_core/include/numpy/libdivide/LICENSE.txt, numpy/_core/src/common/pythoncapi-compat/COPYING, numpy/_core/src/highway/LICENSE, numpy/_core/src/multiarray/dragon4_LICENSE.txt, numpy/_core/src/npysort/x86-simd-sort/LICENSE.md, numpy/_core/src/umath/svml/LICENSE, numpy/fft/pocketfft/LICENSE.md, numpy/linalg/lapack_lite/LICENSE.txt, numpy/ma/LICENSE, numpy/random/LICENSE.md, numpy/random/src/distributions/LICENSE.md, numpy/random/src/mt19937/LICENSE.md, numpy/random/src/pcg64/LICENSE.md, numpy/random/src/philox/LICENSE.md, numpy/random/src/sfc64/LICENSE.md, numpy/random/src/splitmix64/LICENSE.md |
| onnxruntime | 1.32.0 | MIT License | Not declared |
| packaging | 26.4 | Apache-2.0 OR BSD-2-Clause | LICENSE, LICENSE.APACHE, LICENSE.BSD |
| protobuf | 7.37.0 | BSD-3-Clause | Not declared |
| PySide6_Essentials | 6.12.1 | LGPL-3.0-only OR GPL-2.0-only OR GPL-3.0-only | LicenseRef-Qt-Commercial.txt |
| PyYAML | 6.0.4 | MIT | LICENSE |
| setuptools | 84.2.1 | MIT | LICENSE |
| shiboken6 | 6.12.1 | LGPL-3.0-only OR GPL-2.0-only OR GPL-3.0-only | LicenseRef-Qt-Commercial.txt |
| tokenizers | 0.23.3 | Apache Software License | Not declared |
| tqdm | 4.70.1 | MPL-2.0 AND MIT | LICENCE |
| truststore | 0.10.5 | MIT | LICENSE |
| typing_extensions | 4.16.0 | PSF-2.0 | LICENSE |

## Manual review notes

- PySide6_Essentials 6.12.1 and shiboken6 6.12.1 declare LGPL-3.0-only OR GPL-2.0-only OR GPL-3.0-only. This candidate uses dynamically loaded Qt DLLs, includes the LGPL-3.0-only text, and supplies matching QtBase/PySide6/Shiboken6 source archives in the separate Qt source bundle. Review the source offer and exact installed DLL inventory when assessing redistribution obligations.
- ctranslate2 4.4.0 is MIT. Its only Windows compatibility patch replaces its deprecated pkg_resources package-path lookup with the equivalent importlib.resources.files lookup from the Python standard library. The helper is Windows/patches/ctranslate2_windows_compat.py.
- NVIDIA CUDA/cuDNN DLLs are not embedded in the base Setup. They are downloaded from the NVIDIA-published PyPI packages after the user accepts the applicable CUDA and cuDNN terms. The installed runtime records the source wheel, SHA-256, license and metadata under runtime/ThirdPartyNotices/.
- Security review: the pinned runtime and build lock files passed pip-audit with no known vulnerabilities on 2026-12-11. This does not resolve native-library licensing or prove absence of all vulnerabilities.

## Native media runtime

- FFmpeg n9.1 shared build (`autobuild-2026-12-08-12-40`) reports GNU LGPL-3-or-later. Configure includes `--enable-version3`, does not include `--enable-gpl` or `--enable-nonfree`, and disables x264/x265.
- The exact FFmpeg archive SHA-256 is `72de42f51f1010389e26b61e3691c322a8c04350065fabe1e8a26496e114c95d`.
- FFmpeg is invoked as a separate process and emits 16 kHz mono float32 PCM. The application passes the resulting NumPy waveform to Faster-Whisper. PyAV is intentionally excluded from the Windows runtime; the wheel's optional path decoder is patched to remain optional.
- The full source-reference license and patent-notice package is in `Windows/ffmpeg-third-party-licenses/`. `Windows/build.ps1` copies it recursively into the installed application at `ThirdPartyLicenses/FFmpeg/`, alongside FFmpeg's own `LICENSE.txt` and the Qt LGPL text.
- The package contains 88 source-reference rows mapped to the enabled configure options, upstream copyright texts/notices where identified, separate patent documents, configure output and a machine-readable component matrix. It distinguishes build-time headers/helpers from candidate statically linked libraries and is not a byte-level SBOM.
- Copyright notices have been collected, but codec patent rights are not fully cleared by this technical review. LCEVC, HEVC/VVC, AVS3, APV, OpenH264 and AMF each have additional patent considerations; see `docs/FFMPEG-LICENSE-AUDIT.md` and the installed `ThirdPartyLicenses/FFmpeg/README.md`. Do not describe the media runtime as patent-free or fully patent-cleared.
## Source-code bundles

- Windows source-code offer: THIRD_PARTY_SOURCE_OFFER_WINDOWS.md.
- QtBase/PySide6/Shiboken6 corresponding source: kranval-audio-1.3.0-qt-source.zip.
- FFmpeg exact source and build provenance: kranval-audio-1.3.0-ffmpeg-source.zip.
- Source archives are separate release assets. Their exact SHA-256 values are recorded in the source-code offer and release SHA256SUMS.txt.

- The CycloneDX SBOM currently lists 32 application/runtime components but does not expand the static FFmpeg dependency tree. Some entries have no SPDX expression (including the app package and several Python packages), and PySide6/Shiboken6 have duplicate case/name variants. Treat the SBOM as preliminary, not as a complete license inventory.
