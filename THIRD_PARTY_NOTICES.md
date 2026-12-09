# Third-party notices

kranval is distributed under the MIT License. Third-party components retain their own licenses. This document identifies the principal runtime components used by the application; dependencies are installed on the user's Mac by the dependency installer and are not copied as third-party binaries into the kranval app bundle.

## Direct runtime components

| Component | Version | Purpose | License |
|---|---:|---|---|
| [OpenAI Whisper](https://github.com/openai/whisper) | 20240930 | Speech recognition code and model weights | MIT |
| [mlx-qwen3-asr](https://github.com/moona3k/mlx-qwen3-asr) | 0.4.4 | Qwen3-ASR implementation for Apple MLX | Apache-2.0 |
| [Hugging Face Hub](https://github.com/huggingface/huggingface_hub) | 2.6.0 | Qwen model downloads and local cache | Apache-2.0 |

## Model weights

| Model | Download source | License |
|---|---|---|
| Whisper Base, Medium, Large-v3, Large-v3 Turbo | OpenAI Whisper model URLs | MIT |
| Qwen3-ASR 0.6B | https://huggingface.co/Qwen/Qwen3-ASR-0.6B | Apache-2.0 |
| Qwen3-ASR 1.7B | https://huggingface.co/Qwen/Qwen3-ASR-1.7B | Apache-2.0 |

Model files are downloaded only after the user selects a model. Model weights are not embedded in the application, source repository, or release DMG.

## Pinned Python runtime dependency licenses

The public installer uses the tested lock for Apple Silicon, macOS 14+, and Python 3.12 in requirements.lock.txt. License expressions below are taken from the installed package metadata; where metadata lists multiple expressions, all remain applicable. Each installed distribution also retains its own LICENSE and bundled third-party notices.

| Package | Version | License metadata |
|---|---:|---|
| anyio | 4.16.0 | MIT |
| certifi | 2026.11.20 | MPL-2.0 |
| charset-normalizer | 3.5.3 | MIT |
| click | 8.5.1 | BSD-3-Clause |
| filelock | 4.4.1 | MIT |
| fsspec | 2026.9.0 | BSD-3-Clause |
| h11 | 0.16.0 | MIT |
| hf-xet | 1.8.2 | Apache-2.0 |
| httpcore2 | 2.18.1 | BSD-3-Clause |
| httpx2 | 2.18.1 | BSD-3-Clause |
| idna | 3.21 | BSD-3-Clause |
| Jinja2 | 3.1.6 | BSD |
| llvmlite | 0.50.0 | BSD-2-Clause AND Apache-2.0 WITH LLVM-exception |
| MarkupSafe | 3.0.4 | BSD-3-Clause |
| more-itertools | 11.2.1 | MIT |
| mpmath | 1.3.0 | BSD |
| networkx | 3.7 | BSD-3-Clause |
| numba | 0.68.1 | BSD |
| NumPy | 2.5.5 | BSD-3-Clause AND 0BSD AND MIT AND Zlib AND CC0-1.0 |
| packaging | 26.4 | Apache-2.0 OR BSD-2-Clause |
| PyYAML | 6.0.4 | MIT |
| regex | 2026.12.8 | Apache-2.0 AND CNRI-Python |
| requests | 2.34.2 | Apache-2.0 |
| setuptools | 84.2.1 | MIT |
| sympy | 1.14.0 | BSD |
| tiktoken | 0.14.0 | MIT |
| torch | 2.15.0 | Apache-2.0 AND Apache-2.0 WITH LLVM-exception AND BSD-2-Clause AND BSD-3-Clause AND BSL-1.0 AND ISC AND MIT AND Zlib |
| tqdm | 4.70.1 | MPL-2.0 AND MIT |
| truststore | 0.10.5 | MIT |
| typing-extensions | 4.16.0 | PSF-2.0 |
| urllib3 | 2.8.0 | MIT |
| wheel | 0.48.0 | MIT |

This lock is specific to Apple Silicon, macOS 14+, and Python 3.12. Do not copy these version or license assumptions to another platform's dependency set without rechecking the installed distributions. The Python package installer fetches each dependency from its configured package index; the packages are not embedded in kranval.app or the release DMG.

The Whisper 20240930 source archive imports pkg_resources.parse_requirements during wheel generation. The install scripts use setuptools 84.2.1 and a minimal build-only compatibility shim for that function; no vulnerable legacy setuptools version is installed. The temporary wheel-builder and shim are removed after the wheel is created.

## FFmpeg

FFmpeg is a separate executable installed by the user through Homebrew; it is not included in the kranval app bundle or release DMG. The Homebrew FFmpeg formula currently identifies its build as GPL-3.0-or-later. FFmpeg upstream is generally LGPL-2.1-or-later, with optional GPL components changing the license of a configured build. See:

- https://formulae.brew.sh/formula/ffmpeg
- https://ffmpeg.org/legal.html

kranval launches the separately installed ffmpeg executable as an external process; it does not link FFmpeg libraries into the app.

## Notices and source code

The application bundle and release DMG include this notice and the project LICENSE. Third-party packages and model files are fetched from their respective upstream distribution services. Their copyright and license terms are not replaced by the kranval license.
