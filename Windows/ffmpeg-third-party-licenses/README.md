# FFmpeg third-party notices — Windows 1.3.0

This directory accompanies the exact FFmpeg binary included in the Windows 1.3.0 build of `kranval audio`.

## Binary identity

- Builder release: `FFmpeg-Builds/autobuild-2026-12-08-12-40`
- Variant: Windows x86_64 `lgpl-shared`
- FFmpeg version string: `n9.1-15-gf808c539ae`
- FFmpeg source commit: `f808c539ae0d367d5f5a484d06741108ae4ab51f`
- Binary archive SHA-256: `72de42f51f1010389e26b61e3691c322a8c04350065fabe1e8a26496e114c95d`
- The executable reports GNU LGPL version 3 or later.
- Configure output contains `--enable-version3`, no `--enable-gpl` and no `--enable-nonfree`; x264/x265 are disabled.

## Contents

- `github/` — source license files from the exact pinned GitHub revisions.
- `non-github/` — notices from pinned GNU, VideoLAN, Freedesktop, SourceForge, AOMedia and other upstream sources.
- `non-github/LCEVCdec-third-party/` — notices supplied by the LCEVCdec source revision for its build/development dependencies.
- `patents/` — AOMedia, libvpx and libjxl patent notices/grants, and related source licence copies.
- `provenance/` — exact FFmpeg configure output and source-reference manifest.
- `ACTIVE_COMPONENT_LICENSE_MATRIX.md` / `.csv` — source-reference mapping, licence classification, scope and patent review notes.
- `active-components.json` — machine-readable matrix with the exact source references and configure options.

## How to interpret the matrix

The matrix maps builder sources selected for the exact configure options. It is not a byte-level SBOM proving that every listed source was linked into the final FFmpeg DLLs. Some entries are SDK headers, build helpers or system-loader interfaces; they are marked as build-time inputs. The build used `--pkg-config-flags=--static`. PE import-table inspection found the FFmpeg DLL family and Windows system libraries, but this alone does not establish the complete static-link closure or the absence of dynamically loaded vendor components.

## Separate patent considerations

A copyright licence is not necessarily a patent licence. The bundle includes AOMedia Patent License 1.0 material for the relevant AV1 implementation sources, the libvpx patent notice and the libjxl patent grant. The remaining codec notices are not covered by those documents:

- LCEVCdec's BSD-3-Clause-Clear text expressly grants no patent rights; V-Nova's LCEVC patent licensing programme is separate.
- VVenC's BSD-3-Clause-Clear source licence does not itself establish a VVC patent licence.
- Kvazaar's BSD-3-Clause source licence does not itself establish HEVC patent rights.
- UAVS3D/AVS3 and OpenAPV/APV patent coverage was not independently established by this source audit.
- The OpenH264 source licence does not itself grant patent rights. The Cisco royalty coverage described for Cisco's separately supplied binary must not be assumed to cover this source-built FFmpeg dependency.
- AMD's AMF SDK notice expressly does not grant AMD IP rights relating to media codec standards.

These are unresolved patent-scope items, not a finding of infringement. No statement that the FFmpeg distribution is patent-free or fully patent-cleared should be made on the basis of this bundle.

## Review boundary

The exact source revisions and notice texts have been collected for the builder references mapped to the enabled configure options. File-level exceptions, nested source notices, generated code and the exact object-file link closure are not fully represented by a root-level source manifest. A legal review in the intended distribution territories remains separate from this technical audit.

This package records technical provenance and notices; it is not legal advice or a legal opinion about distribution rights or patent non-infringement.
