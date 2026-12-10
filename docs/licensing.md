# Licensing notes

## kranval audio

The application source code is distributed under the MIT License. See the repository LICENSE file.

## Embedded runtime

The application bundle includes CPython 3.12.16 from the pinned Python Build Standalone release (Astral, 20261208). Python Build Standalone is licensed under MPL-2.0; CPython and its bundled components retain their upstream licenses. The distribution's MPL-2.0 license and CPython LICENSE.txt are included in the app bundle under Contents/Resources/Legal.

The embedded Python packages are pinned in requirements.lock.txt. Their license expressions and the model licenses are listed in THIRD_PARTY_NOTICES.md. Package license files and metadata are retained in the app bundle.

## Media decoding

AVFoundation and CoreMedia supplied by macOS are used first. If a format cannot be decoded by AVFoundation, kranval audio launches its bundled FFmpeg 8.1.4 helper.

FFmpeg is built from the unmodified official source with GPL, nonfree and version3 components disabled. The resulting build is LGPL-2.1-or-later. The LGPL license and build configuration are included in the app bundle, and the exact source archive is attached to each GitHub release.

## Models

Model weights are downloaded only after a user selects a model. Whisper weights are distributed under MIT; Qwen3-ASR weights are distributed under Apache-2.0. See THIRD_PARTY_NOTICES.md for model links and exact names.
