# Licensing

## kranval source code

The kranval source code is released under the MIT License. The copyright notice is in the repository's LICENSE file.

The MIT license applies only to original kranval code and does not replace the licenses of separately distributed libraries, tools, or model weights.

## Third-party components

The principal runtime components are:

- OpenAI Whisper code and model weights: MIT.
- mlx-qwen3-asr: Apache-2.0.
- Qwen3-ASR model weights: Apache-2.0; the application pins immutable upstream revisions listed in THIRD_PARTY_NOTICES.md.
- Apple MLX 0.32.2 and mlx-metal: MIT; preserve notices distributed with the wheels.
- setuptools 84.2.1: MIT; used in both runtime and the temporary Whisper wheel builder. Whisper 20240930's legacy pkg_resources.parse_requirements import is satisfied by a minimal, build-only compatibility shim; no obsolete setuptools release is installed.
- Hugging Face Hub: Apache-2.0.
- FFmpeg: separately installed by the user. The Homebrew formula currently marks its build GPL-3.0-or-later; FFmpeg upstream licensing depends on enabled components.

See THIRD_PARTY_NOTICES.md for upstream links and the principal transitive dependencies.

## Distribution model

The release DMG contains the kranval app bundle, project documentation, license notices, and a dependency installer. The macOS arm64 / Python 3.12 runtime dependency versions are fixed in requirements.lock.txt and copied into the app bundle. It does not redistribute Python, FFmpeg, Whisper checkpoints, Qwen checkpoints, or other downloaded model weights.

The dependency installer downloads Python and FFmpeg from Homebrew and Python packages from their configured package index. Models are downloaded only after the user selects them in the app.

## Release gate

Before every public binary release:

1. Check direct dependency versions and upstream license notices.
2. Keep the third-party notices synchronized with the runtime requirements.
3. Confirm that no model weights, user recordings, or cached credentials are in the release.
4. Confirm FFmpeg remains a separately installed external executable unless its exact redistribution terms have been reviewed.
5. Sign the app with Developer ID, enable Hardened Runtime, notarize with Apple's notary service, and staple the ticket to the app and DMG.
