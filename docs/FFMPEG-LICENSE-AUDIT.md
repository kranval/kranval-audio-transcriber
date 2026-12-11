# FFmpeg external-library license audit — Windows 1.3.0

## Binary identity

- Builder: FFmpeg-Builds `autobuild-2026-12-08-12-40`, Windows x86_64 `lgpl-shared` variant.
- FFmpeg: `n9.1-15-gf808c539ae`; source commit `f808c539ae0d367d5f5a484d06741108ae4ab51f`.
- Binary archive SHA-256: `72de42f51f1010389e26b61e3691c322a8c04350065fabe1e8a26496e114c95d`.
- The shipped executable's `-L` output identifies GNU LGPL version 3 or later.
- The exact configure output and builder source archive are in `kranval-audio-1.3.0-ffmpeg-source.zip`.

## Configure-level license checks

The exact executable reports `--enable-version3`. It does **not** report `--enable-gpl` or `--enable-nonfree`.

| Component / option | Exact build state | License significance |
|---|---|---|
| FFmpeg core | LGPL v3 or later | Confirmed by `ffmpeg.exe -L` and `runtime/ffmpeg/LICENSE.txt`. |
| GMP | Enabled (`--enable-gmp`) | FFmpeg's license matrix identifies GMP as LGPL-3; `--enable-version3` is present. |
| libaribb24 | Enabled (`--enable-libaribb24`) | FFmpeg's license matrix identifies it as LGPL-3; `--enable-version3` is present. |
| OpenCORE AMR-NB / AMR-WB | Enabled (`--enable-libopencore-amrnb`, `--enable-libopencore-amrwb`) | FFmpeg identifies OpenCORE as Apache-2.0; version 3 is enabled. |
| libvmaf | Enabled (`--enable-libvmaf`) | FFmpeg's current license documentation identifies VMAF as Apache-2.0; version 3 is enabled. |
| GPL-only options | Not enabled | No `--enable-gpl`; `avisynth`, `frei0r`, `davs2`, `rubberband`, `vidstab`, `x264`, `x265`, `xavs2`, and `xvid` are disabled. `smbclient` is not enabled. |
| Nonfree / FDK AAC | Not enabled | No `--enable-nonfree`; `--disable-libfdk-aac` is explicit. |
| OpenSSL | Not enabled | It appears in the builder's general source-reference list but not in the exact configure options. |

References: [FFmpeg LICENSE.md](https://github.com/FFmpeg/FFmpeg/blob/master/LICENSE.md) and [FFmpeg external-library documentation](https://ffmpeg.org/general.html). These documents explain the GPL, LGPL-3, Apache-2.0 and nonfree categories; this audit applies those categories to the exact configure output above.

## Shipped DLL inventory and linkage

The runtime contains seven FFmpeg DLLs: `avcodec-63.dll`, `avdevice-63.dll`, `avfilter-12.dll`, `avformat-63.dll`, `avutil-61.dll`, `swresample-7.dll`, and `swscale-10.dll`.

PE import-table inspection of `ffmpeg.exe` and all seven DLLs found imports from Windows system libraries and the FFmpeg DLL family; it found no separate third-party codec-library DLLs in the FFmpeg runtime directory. The exact build uses `--pkg-config-flags=--static`, so external libraries are statically incorporated into the FFmpeg shared libraries. They must be reviewed as part of the combined FFmpeg binary, not as independently shipped DLLs.

## Corresponding source and provenance

The FFmpeg source bundle contains the exact FFmpeg source snapshot, the matching FFmpeg-Builds builder-script archive, the configure output, `ffmpeg-source-references.json` (133 source-reference entries, 126 unique package names), and `FFMPEG_SOURCE_MANIFEST.md`. The builder scripts contain exact selectors where the JSON revision is a tag or other selector. For example, `scripts.d/50-libmp3lame.sh` pins LAME to SVN revision `7153`. Some references are for inactive build dependencies; the active configure options in `ffmpeg-buildconf.txt` determine what is linked.

Inspection of the builder archive found only its own top-level `LICENSE` file; it does not bundle license texts for the external dependencies. The CycloneDX SBOM lists 32 application/runtime components but does not expand the statically linked FFmpeg dependency tree, and several SBOM entries have no SPDX expression. The SBOM is therefore not a complete third-party license inventory.

## Remaining notice work and release decision

Configure-level review found no GPL or nonfree build options and confirmed that the special LGPL-3 / Apache-2.0 cases use `--enable-version3`. Source provenance is available.

This is **not yet a complete per-component notice audit**: the source-reference manifest does not contain SPDX identifiers or the text of every active dependency's license. Individual license texts, copyright notices and any patent notices still need to be collected and checked against the active dependency set. Until that notice package is complete, keep this candidate as a test candidate; do not describe the FFmpeg distribution as fully license-cleared or publish an unrestricted public binary release.

This is a technical provenance and license-classification record, not legal advice.