# FFmpeg corresponding-source record — Windows runtime

## Exact binary provenance

- FFmpeg: n9.1-15-gf808c539ae
- FFmpeg source commit: f808c539ae0d367d5f5a484d06741108ae4ab51f
- Builder release: FFmpeg-Builds/FFmpeg-Builds autobuild-2026-12-08-12-40
- Binary variant: Windows x86_64, LGPL shared
- Binary archive: ffmpeg-n9.1-15-gf808c539ae-win64-lgpl-shared-9.1.zip
- Binary archive URL: https://github.com/FFmpeg-Builds/FFmpeg-Builds/releases/download/autobuild-2026-12-08-12-40/ffmpeg-n9.1-15-gf808c539ae-win64-lgpl-shared-9.1.zip
- Binary archive SHA-256: 72de42f51f1010389e26b61e3691c322a8c04350065fabe1e8a26496e114c95d
- FFmpeg reports LGPL version 3 in ffmpeg -L; LICENSE.txt is included in the application.
- Build configuration enables shared libraries and disables static FFmpeg libraries, GPL, nonfree, libx264 and libx265.

## Included exact corresponding source

- ffmpeg-source-gf808c539ae.tar.gz is the FFmpeg source tree archived at the exact commit above.
- ffmpeg-builds-source-autobuild-2026-12-08-12-40.tar.gz contains the exact builder release and scripts, including pinned external source revisions.
- ffmpeg-buildconf.txt is the captured configure output from the shipped executable.
- ffmpeg-source-references.json lists source repositories/revisions used by the builder scripts.

## External source repositories

Each repository and revision below is pinned to the corresponding build script. Clone the repository and check out the stated revision to retrieve the exact upstream source. Dependencies not included in the active FFmpeg configure options are still present in the builder recipe archive but may not be linked into the shipped runtime.

| Package | Upstream repository | Revision |
|---|---|---|
| mingw-std-threads | https://github.com/meganz/mingw-std-threads.git | c931bac289dd431f1dd30fc4a5d1a7be36668073 |
| mingw | https://git.code.sf.net/p/mingw-w64/mingw-w64.git | 41eb042358a52011b35350392130dcdc94a8ead8 |
| xorg-macros | https://gitlab.freedesktop.org/xorg/util/macros.git | ea1e15a4909ac8b03b2c5a08ac3810b385985157 |
| libiconv | https://git.savannah.gnu.org/git/libiconv.git | baaba39736e3b498e1597bf0e5e899b1f753fb01 |
| libiconv | https://git.savannah.gnu.org/git/gnulib.git | f9e4c24e9bf3f878a11505a8d06bec965f0fca02 |
| zlib | https://github.com/madler/zlib.git | 99623ef7097352da7993ba614161fd6a311e046e |
| fftw3 | https://github.com/FFTW/fftw3.git | a7b679c528330cf6258253d6dcf5ec90552e6c93 |
| fribidi | https://github.com/fribidi/fribidi.git | 15393e4937aa95bcf865d92143735746aeb654fa |
| gmp | https://github.com/BtbN/gmplib.git | f9095918ead819c0a2340232891b5acac24b8085 |
| libogg | https://github.com/xiph/ogg.git | 06a5e0262cdc28aa4ae6797627a783b5010440f0 |
| libpng | https://github.com/glennrp/libpng.git | 5408ee7a2e56555cc4b0acc4051ae241fee38cf3 |
| libxml2 | https://github.com/GNOME/libxml2.git | 21c8223ac091b81d5914c52eb20b1b063e29cb92 |
| openssl | https://github.com/openssl/openssl.git | openssl-3.6.5 |
| xz | https://github.com/tukaani-project/xz.git | f54febc540607b3bdee0a0e6793355df2a7e9f61 |
| brotli | https://github.com/google/brotli.git | 3dce8720b74194027c7b4cf42dee5bd159786df5 |
| freetype | https://gitlab.freedesktop.org/freetype/freetype.git | dbb00e529e69a2be629a9ef98498e4f9b188aab1 |
| fontconfig | https://gitlab.freedesktop.org/fontconfig/fontconfig.git | bb21be622280981392c0335fc22202fbba46d247 |
| harfbuzz | https://github.com/harfbuzz/harfbuzz.git | 8f1a4e0634a35182e5dd04401edcf57acf5eb12e |
| freetype | https://gitlab.freedesktop.org/freetype/freetype.git | dbb00e529e69a2be629a9ef98498e4f9b188aab1 |
| lcms2 | https://github.com/mm2/Little-CMS.git | ed288c301bd85eaabcb9e1ae0f73540c5f129e1e |
| libffi | https://github.com/libffi/libffi.git | de7afe7aa9e8ab7ac36429428a7222caae1e7988 |
| libsamplerate | https://github.com/libsndfile/libsamplerate.git | 0844c208f683527c08ea8a80acc13b398aa9c8bf |
| libudfread | https://code.videolan.org/videolan/libudfread.git | b0bc6957e7e07d5f35391f210596d9eb71cffdd9 |
| libunibreak | https://github.com/adah1972/libunibreak.git | ff24f284a567a006c183b3507b6c650d6ec68b94 |
| libvorbis | https://github.com/xiph/vorbis.git | 1b75110b5a2754ba1931d82dd83cb822b266a21d |
| opencl | https://github.com/KhronosGroup/OpenCL-Headers.git | 82f60316cc142e7b21dc1d8983b26de18858fbd9 |
| opencl | https://github.com/KhronosGroup/OpenCL-ICD-Loader.git | d0be526adb156de7f701024acc811182c984d4c5 |
| pcre2 | https://github.com/PCRE2Project/pcre2.git | 49d26bca00694ae940adde6d8bd056d8bfc168fa |
| pixman | https://gitlab.freedesktop.org/pixman/pixman.git | b88b92e512a33a222e08352e87ff90a57d33c7b5 |
| pulseaudio | https://gitlab.freedesktop.org/pulseaudio/pulseaudio.git | 819f2c06ccdc105739e1c714de968f2af1d3e205 |
| vmaf | https://github.com/Netflix/vmaf.git | cf677baaa039723876fff8c2677164f25102e684 |
| xcbproto | https://gitlab.freedesktop.org/xorg/proto/xcbproto.git | dea37a7033abfdef3376dc9ad5e8756e9fee959b |
| xproto | https://gitlab.freedesktop.org/xorg/proto/xorgproto.git | 6d3907b6d5dc4aa7d7ee6ee5d7d8714e7466630b |
| xtrans | https://gitlab.freedesktop.org/xorg/lib/libxtrans.git | 79f6b0bfe2170496e8c37626043d009f4cd3f1e1 |
| libxau | https://gitlab.freedesktop.org/xorg/lib/libxau.git | be1daeb909f1d678e7859ac1555e90b4e768d5c4 |
| libxcb | https://gitlab.freedesktop.org/xorg/lib/libxcb.git | aa7f3256060451ad65a38feeccf792f44181a4e0 |
| libx11 | https://gitlab.freedesktop.org/xorg/lib/libx11.git | bf893321132251b17b5224fa8830787b45aec4f6 |
| libxext | https://gitlab.freedesktop.org/xorg/lib/libxext.git | 4770cdff013c036ba4f043b2c895d1b0bfeb0973 |
| libxfixes | https://gitlab.freedesktop.org/xorg/lib/libxfixes.git | 156e1e39c518f0443073e9c27071e4eceb02e3c0 |
| libxi | https://gitlab.freedesktop.org/xorg/lib/libxi.git | 9584453906a144fb8b4dbe92d9bf79219391f8e1 |
| libxinerama | https://gitlab.freedesktop.org/xorg/lib/libxinerama.git | 92d8f35d672537721dcd3a071d04306aa065c29b |
| libxrender | https://gitlab.freedesktop.org/xorg/lib/libxrender.git | 3aff9046bc91b31cc3dd6974876c29bc309a250a |
| libxscrnsaver | https://gitlab.freedesktop.org/xorg/lib/libxscrnsaver.git | 723953c9a8dba44bcb1866cf06a54be74fbb8089 |
| libxxf86vm | https://gitlab.freedesktop.org/xorg/lib/libxxf86vm.git | cf0c73fe2d5847eec3fb966487769f460c722cc4 |
| libglvnd | https://gitlab.freedesktop.org/glvnd/libglvnd.git | 8731041dbd78566bffafb5145aec8b8df8b5260e |
| libxcursor | https://gitlab.freedesktop.org/xorg/lib/libxcursor.git | 15efad7ccd035f5d1ddc8d437e047569d1775fa7 |
| libxrandr | https://gitlab.freedesktop.org/xorg/lib/libxrandr.git | cc7082d2af97458dbb6d7e4bbda7b8884030e05f |
| libxv | https://gitlab.freedesktop.org/xorg/lib/libxv.git | f315ec50fcad9bdbaed46c3e78dc5e7fe209f933 |
| xxhash | https://github.com/Cyan4973/xxHash.git | 2ec67caeb18ec15ae60c0853174331089acddfc0 |
| zstd | https://github.com/facebook/zstd.git | de6359d7ea2949afa1407ed2fc2423777ebf1e23 |
| vulkan-headers | https://github.com/KhronosGroup/Vulkan-Headers.git | v1.4.368 |
| vulkan-loader | https://github.com/BtbN/Vulkan-Shim-Loader.git | 65b3936528cd92eb4ea3de485d03f858a3850484 |
| vulkan-loader | https://github.com/KhronosGroup/Vulkan-Headers.git | v1.4.368 |
| shaderc | https://github.com/google/shaderc.git | 05814952134d09f8b54ae925afe578fc341cf6c1 |
| spirv-cross | https://github.com/KhronosGroup/SPIRV-Cross.git | 57e4efcc84112abcd426dc5ec248b5339bee04f2 |
| spirv-headers | https://github.com/KhronosGroup/SPIRV-Headers.git | 5c6004e758e0c80185ef2cee93ae5c10fa342a5b |
| amf | https://github.com/GPUOpen-LibrariesAndSDKs/AMF.git | 57ee0cfb0e1a08d9041f77435653794c1b012be0 |
| aom | https://aomedia.googlesource.com/aom | aac27b8f291ed449fac576bcce0ad0ca189be851 |
| avisynth | https://github.com/AviSynth/AviSynthPlus.git | 5da089a5889a69ebacc25139c7718b4ab12f3cfb |
| chromaprint | https://github.com/acoustid/chromaprint.git | 3b38c100022bdfb49be7797c4828a476f1621d55 |
| dav1d | https://code.videolan.org/videolan/dav1d.git | 6c7bee685677fd997a431302be4fea8ea4017606 |
| davs2 | https://github.com/pkuvcl/davs2.git | b41cf117452e2d73d827f02d3e30aa20f1c721ac |
| libdvdcss | https://code.videolan.org/videolan/libdvdcss.git | 811ce97a1d4d1c9d936f4b2707f533a9ef768251 |
| libdvdread | https://code.videolan.org/videolan/libdvdread.git | 0f30df53125b564ef45903714403ce0a1e6c5e9e |
| libdvdnav | https://code.videolan.org/videolan/libdvdnav.git | 8147ccd35e5aae4afdd21171cf7b6b4d8f179d28 |
| fdk-aac | https://github.com/mstorsjo/fdk-aac.git | ec82feb39662ac77e24ee9b324d5962e91bc79c5 |
| ffnvcodec | https://github.com/FFmpeg/nv-codec-headers.git | f2053071ea93137255b6dcf42e9b4c9e0965a44e |
| ffnvcodec | https://github.com/FFmpeg/nv-codec-headers.git | ced4f8eba3ba5dd431932cba17928f0dffdaeb2b |
| ffnvcodec | https://github.com/FFmpeg/nv-codec-headers.git | 833faee5f7b8d3f56444347c587f4aed11ee213f |
| frei0r | https://github.com/dyne/frei0r.git | f09dad3aeb8160244febac49589e47a1513549d4 |
| gme | https://github.com/libgme/game-music-emu.git | 8238afd9503a59ffcec0e2685584d5ce819ad7c6 |
| kvazaar | https://github.com/ultravideo/kvazaar.git | ec7562da7f5971f9fa3f984db358371e74bf3c7d |
| lcevcdec | https://github.com/v-novaltd/LCEVCdec.git | e295d8438ba554bc541fb269baa9cbd567b626a8 |
| libaribb24 | https://github.com/nkoriyama/aribb24.git | 5e9be272f96e00f15a2f3c5f8ba7e124862aec38 |
| libaribcaption | https://github.com/xqq/libaribcaption.git | d59c9d6403645dd7e8098b02b887a6723b15259b |
| libass | https://github.com/libass/libass.git | 21b5a54fceff49c126c201d4b51c6445287a5072 |
| libbluray | https://code.videolan.org/videolan/libbluray.git | 4613535451af402c6d72665e8cd88be1b29c9158 |
| libpsl | https://github.com/rockdaboot/libpsl.git | 88331dae18f1824ab033f7e77880cf65814fc21a |
| libpsl | https://github.com/publicsuffix/list.git | ee4f2faaca9387a7cf3d433e68484b82c9542543 |
| nghttp2 | https://github.com/nghttp2/nghttp2.git | c785bf23f9d77966085ae1b32717f3e8c8d12090 |
| nghttp3 | https://github.com/ngtcp2/nghttp3.git | e06a63ac6a0267149b480cd7fe04c8ea9a366d9e |
| ngtcp2 | https://github.com/ngtcp2/ngtcp2.git | 9595a0dda7990b95cc2ff728d2524d7db0a8b7f3 |
| libcurl | https://github.com/curl/curl.git | d999cc6c6bb1f73ca60593355e522f97240317ad |
| libjxl | https://github.com/libjxl/libjxl.git | a14f4e0ff32c07cbd19eae144c850e8bbfee2261 |
| libmp3lame | https://svn.code.sf.net/p/lame/svn/trunk/lame | See script 50-libmp3lame.sh for source selection |
| libopus | https://github.com/xiph/opus.git | f1afc4222aff7c5456d27581ec618ae64158fbe1 |
| libplacebo | https://code.videolan.org/videolan/libplacebo.git | e608e5b799b6515af2689fddbbed66ffae7b724c |
| mbedtls | https://github.com/ARMmbed/mbedtls.git | v4.3.0 |
| librist | https://code.videolan.org/rist/librist.git | a911bee8904d88beb1ccd3349ff9a3de1cadc1a6 |
| glib | https://github.com/GNOME/glib.git | 5cf924587ed152260d85c6ca8733546bcad5ee42 |
| cairo | https://gitlab.freedesktop.org/cairo/cairo.git | 07adef44b00a9765e9bdb92c4e6f3772debc83c2 |
| pango | https://github.com/GNOME/pango.git | 6bd640fdbdfe4d751cc17e0fff25caa6a372d303 |
| librsvg | https://github.com/GNOME/librsvg.git | a6ab2529560de5e17551a9ca3ed9e8a9b9bc9a2e |
| libssh | https://gitlab.com/libssh/libssh-mirror.git | 5138d46fd3b844d525b05938bf55a6d0d924c8d2 |
| libtheora | https://github.com/xiph/theora.git | 28fd5ec77f0ad0e07a371cef1047828116f6bd8a |
| libvpx | https://chromium.googlesource.com/webm/libvpx | 7e000a41a7727d5b9477dbbe5727431560d6a16c |
| libwebp | https://chromium.googlesource.com/webm/libwebp | 67b8354c37d21f36d6d5cdd027ca0bcf94d3243d |
| libzmq | https://github.com/zeromq/libzmq.git | 46493370217ac135246617fa2f6ac819d8b61bfc |
| lv2 | https://github.com/lv2/lv2.git | 3c57dae600a5ad8d05acd53ee3490f7d91cb7be6 |
| serd | https://github.com/drobilla/serd.git | b621b0bc790d1e8102d3138ead16b974ddda8432 |
| zix | https://github.com/drobilla/zix.git | 17d632393f5addb6fa24dda2927b96515407cca7 |
| sord | https://github.com/drobilla/sord.git | 4b5232bb91e7f2f1b84df384494d073fabbcd312 |
| sratom | https://github.com/lv2/sratom.git | 9e8ee84eed502e6030ce8bb49694fd28542b08fc |
| lilv | https://github.com/lv2/lilv.git | 4b8f30055fa5cb4134a2eb45fc1555bc04289314 |
| onevpl | https://github.com/intel/libvpl.git | 412c5cffe3022d5ebb8a955c3b30afe7bd2e3929 |
| openal | https://github.com/kcat/openal-soft.git | 0609c8df5848040a13d67d790ac65ed95fad265f |
| openapv | https://github.com/AcademySoftwareFoundation/openapv.git | 3f0291391dbb1fbc27229b2543aad4ce778b0d72 |
| opencore-amr | https://git.code.sf.net/p/opencore-amr/code | 7dba8c32238418ce0b316a852b2224df586ca896 |
| openh264 | https://github.com/cisco/openh264.git | 1bca62311e447fd9c39fc93de2c4b96cd5ce971c |
| openjpeg | https://github.com/uclouvain/openjpeg.git | 8314119b067c0fc77834731168daaebd379fdb12 |
| openmpt | https://github.com/OpenMPT/openmpt.git | ad7ba02b3fd1212e65cca02c41476af4368491ce |
| rav1e | https://github.com/xiph/rav1e.git | 31435de9d76fddd38f6dcc31d4014574cebb2092 |
| rubberband | https://github.com/breakfastquay/rubberband.git | e4296ac80b1170018a110bc326fd0d45a0eb27d6 |
| sdl | https://github.com/libsdl-org/SDL.git | fe30456e94e89ef2cab50172121bffb7f7f50830 |
| snappy | https://github.com/google/snappy.git | 946606459314e55d029c85f9a8c46f8809467f0f |
| soxr | https://git.code.sf.net/p/soxr/code | 945b592b70470e29f917f4de89b4281fbbd540c0 |
| srt | https://github.com/Haivision/srt.git | 23af65f7dafb0f65b80312b859f80aeece557924 |
| svtav1 | https://github.com/AOMediaCodec/SVT-AV1.git | 5fdf6b2f373bd96256bb6b45f892077b1b4431d9 |
| twolame | https://github.com/njh/twolame.git | 6fced852d4d5cfad58cf9dbe3ea619b08e87d398 |
| uavs3d | https://github.com/uavs3/uavs3d.git | 0e20d2c291853f196c68922a264bcd8471d75b68 |
| libpciaccess | https://gitlab.freedesktop.org/xorg/lib/libpciaccess.git | e33aa5fd28f63b9842e36c1a8a954577eec042e3 |
| libdrm | https://gitlab.freedesktop.org/mesa/drm.git | 33fab8cbca7f7581e955a675597d14412702edc4 |
| libva | https://github.com/intel/libva.git | f052e984e0c8bf10784198cc311b23c567b1367f |
| vapoursynth | https://github.com/vapoursynth/vapoursynth.git | R82 |
| vidstab | https://github.com/georgmartius/vid.stab.git | e2445c4081658318223762a696eb1c645c2d7168 |
| vvenc | https://github.com/fraunhoferhhi/vvenc.git | 7804c92e133983e5d81c88d0ae642201d73ee457 |
| whisper | https://github.com/ggml-org/whisper.cpp.git | aba02defd6bb6ff5de63721c21e3456645c153e2 |
| x264 | https://code.videolan.org/videolan/x264.git | 0480cb05fa188d37ae87e8f4fd8f1aea3711f7ee |
| x265 | https://github.com/Multicorewareinc/x265.git | 217c4f9b88a06513afb7ea44d55b832d6618f80c |
| xavs2 | https://github.com/pkuvcl/xavs2.git | eae1e8b9d12468059bdd7dee893508e470fa83d8 |
| xvid | https://svn.xvid.org/trunk/xvidcore | See script 50-xvid.sh for source selection |
| zimg | https://github.com/sekrit-twc/zimg.git | 67e0603271c080e22c8429856dd4a8a56587e61e |
| zvbi | https://github.com/zapping-vbi/zvbi | 34bb6f660c5c1bacd4a66cc7b22311e4ca3c1ab5 |

## Build configuration

See ffmpeg-buildconf.txt for the full compiler/configure options emitted by the exact binary. The LGPL build was produced without enabling the FFmpeg GPL or nonfree options; x264/x265 are explicitly disabled. Separate external components retain their own licenses and notices, which are present in their corresponding upstream source repositories.

## Build/source retrieval

FFmpeg upstream: https://github.com/FFmpeg/FFmpeg

FFmpeg-Builds upstream: https://github.com/FFmpeg-Builds/FFmpeg-Builds/releases/tag/autobuild-2026-12-08-12-40

To retrieve any Git source at a pinned revision, use git clone <repository> and git checkout <revision>. Non-Git revision selectors and additional repositories are recorded verbatim in ffmpeg-source-references.json and the builder scripts.
