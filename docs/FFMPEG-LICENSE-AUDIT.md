# FFmpeg external-library license audit — Windows 1.3.0

## Binary identity

- Builder: FFmpeg-Builds `autobuild-2026-12-08-12-40`, Windows x86_64 `lgpl-shared`.
- FFmpeg: `n9.1-15-gf808c539ae`, source commit `f808c539ae0d367d5f5a484d06741108ae4ab51f`.
- Exact downloaded archive SHA-256: `72de42f51f1010389e26b61e3691c322a8c04350065fabe1e8a26496e114c95d`.
- FFmpeg `-L` identifies GNU LGPL version 3 or later.
- The exact configure output has `--enable-version3`, but not `--enable-gpl` or `--enable-nonfree`; x264/x265 are disabled.

## Linkage and provenance

The shipped runtime contains seven FFmpeg DLLs (`avcodec-63`, `avdevice-63`, `avfilter-12`, `avformat-63`, `avutil-61`, `swresample-7`, `swscale-10`) plus `ffmpeg.exe` and `ffprobe.exe`. PE import-table inspection found Windows system libraries and the FFmpeg DLL family; no separate third-party codec DLLs were found in the FFmpeg runtime directory. The builder uses `--pkg-config-flags=--static`, so external libraries selected through pkg-config are built for static incorporation into the FFmpeg shared DLL family.

The builder source-reference manifest has 133 entries; the audit maps 88 source-reference entries to the 64 enabled configure options. Some references are SDK headers, system API interfaces or build helpers, not necessarily linked runtime code. The source manifest is not a byte-level SBOM of the final DLLs, and not every listed source should be described as a separately shipped component.

## Notice package

The accompanying `Windows/ffmpeg-third-party-licenses/` directory now contains upstream root license texts/notices for the identified source references where available, separate AOMedia/libvpx/libjxl patent notices, the exact configure output, pinned source-reference manifest, CSV/Markdown component matrix and a human-readable README. The installer build copies this complete directory to `ThirdPartyLicenses/FFmpeg/`.

Special license categories include GMP and libaribb24 (LGPL-3), OpenCORE-AMR (Apache-2.0), and numerous permissive, LGPL, MPL and other components. The matrix records per-component classifications rather than claiming the entire set is covered by FFmpeg's own LGPL text. Some dependencies have file-level exceptions, dual licensing, nested notices or generated code that require component-specific review.

## Patent boundary

Patent rights remain distinct from copyright licences. AOMedia Patent License 1.0 material is included for AOM/AV1 implementations; separate libvpx patent and libjxl patent notices are also included. However, the source-level audit does not establish a general patent clearance for every enabled media codec. In particular:

- LCEVCdec's BSD-3-Clause-Clear licence expressly grants no patent rights; separate LCEVC licensing may apply.
- VVenC's BSD-3-Clause-Clear source licence does not itself grant VVC patent rights.
- Kvazaar's BSD-3-Clause source licence does not establish HEVC patent rights.
- UAVS3D/AVS3 and OpenAPV/APV patent coverage has not been independently established.
- OpenH264's source BSD licence does not itself grant patent rights. Cisco's royalty coverage for its separately supplied binary is not evidence that a source-built FFmpeg dependency is covered.
- AMD AMF's notice says AMD grants no intellectual-property rights for codec standards.

These are unverified patent-coverage items, not a finding of infringement. This technical audit must not be presented as a legal opinion or a claim that the FFmpeg distribution is patent-free.

## Conclusion

The source-level copyright-notice package has been assembled and is included in the Windows installer build. LGPL/version3 configure checks and source provenance are recorded. The technical work does not resolve every file-level exception, every statutory notice obligation or patent rights in the intended distribution jurisdictions. A legal review remains a separate release consideration.
