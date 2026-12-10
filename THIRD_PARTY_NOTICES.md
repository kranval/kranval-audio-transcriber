# Third-party notices

kranval audio is distributed under the MIT License. Third-party components retain their own licenses. This release embeds a portable CPython runtime and Python packages in the application bundle. Media decoding uses AVFoundation supplied by macOS first, then the bundled FFmpeg 8.1.4 helper as a fallback.

## Embedded Python runtime

| Component | Version | Purpose | License |
|---|---:|---|---|
| [Python Build Standalone](https://github.com/astral-sh/python-build-standalone) | 20261208 | Portable CPython distribution used in the app bundle | MPL-2.0 |
| [CPython](https://www.python.org/) | 3.12.16 | Embedded Python interpreter and standard library | PSF-2.0 and bundled component notices |

The Python Build Standalone MPL-2.0 license and the CPython LICENSE.txt are included in kranval audio.app under Contents/Resources/Legal. The upstream Python Build Standalone source is available at the project URL above. The CPython license file includes notices for Python and bundled standard-library components.

## Direct recognition components

| Component | Version | Purpose | License |
|---|---:|---|---|
| [OpenAI Whisper](https://github.com/openai/whisper) | 20240930 | Whisper speech-recognition engine | MIT |
| [mlx](https://github.com/ml-explore/mlx) | 0.32.5 | Apple Silicon machine-learning framework | MIT |
| [mlx-metal](https://github.com/ml-explore/mlx) | 0.32.5 | MLX Metal GPU backend | MIT |
| [mlx-qwen3-asr](https://github.com/moona3k/mlx-qwen3-asr) | 0.4.4 | Qwen3-ASR implementation for MLX | Apache-2.0 |
| [PyTorch](https://pytorch.org/) | 2.15.0 | Whisper tensor and neural-network runtime | Apache-2.0 and bundled third-party licenses |
| [Hugging Face Hub](https://github.com/huggingface/huggingface_hub) | 2.6.0 | Qwen model downloads and local cache | Apache-2.0 |

## Model weights

| Model | Download source | License |
|---|---|---|
| Whisper Base, Medium, Large-v3, Large-v3 Turbo | OpenAI Whisper model URLs | MIT |
| Qwen3-ASR 0.6B | https://huggingface.co/Qwen/Qwen3-ASR-0.6B | Apache-2.0 |
| Qwen3-ASR 1.7B | https://huggingface.co/Qwen/Qwen3-ASR-1.7B | Apache-2.0 |

Model files are downloaded only after the user selects a model. Model weights are not embedded in the application, source repository, or release DMG.

## Pinned Python runtime dependency licenses

The exact Apple Silicon / macOS 14+ / Python 3.12 dependency set is pinned in requirements.lock.txt. License expressions below are taken from the installed package metadata; where metadata lists multiple expressions, all remain applicable. Each distribution retains its license metadata and bundled notices inside the app bundle.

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
| tqdm | 4.70.1 | MPL-2.0 AND MIT |
| truststore | 0.10.5 | MIT |
| typing-extensions | 4.16.0 | PSF-2.0 |
| urllib3 | 2.8.0 | MIT |
| wheel | 0.48.0 | MIT |

PyTorch's package metadata lists additional licenses for bundled components (Apache-2.0, Apache-2.0 WITH LLVM-exception, BSD-2-Clause, BSD-3-Clause, BSL-1.0, ISC, MIT and Zlib). Their notices remain in the bundled package metadata.

## Native and fallback media decoding

kranval audio uses Apple's AVFoundation and CoreMedia frameworks first to read audio tracks from supported media files. When AVFoundation cannot decode a selected file, the app invokes a bundled FFmpeg helper and converts the first audio stream to mono 16 kHz PCM for recognition.

| Component | Version | Purpose | License |
|---|---:|---|---|
| [FFmpeg](https://ffmpeg.org/) | 8.1.4 | Bundled fallback media decoder for additional audio/video formats | LGPL-2.1-or-later |

FFmpeg is built from the unmodified official FFmpeg source archive for Apple Silicon / macOS 14+. The build disables GPL, nonfree and version3 components and verifies the corresponding configuration flags are set to zero. The application includes the LGPL 2.1 license and build configuration under Contents/Resources/Legal. The exact upstream source archive (`ffmpeg-8.1.4-source.tar.xz`) is published with each GitHub release.

## Notices and source code

The application bundle includes this notice, the project LICENSE, the CPython license file, the Python Build Standalone MPL-2.0 license, the FFmpeg LGPL 2.1 license and FFmpeg build configuration. Third-party Python wheels retain their distribution license metadata and license files. Model files are fetched from their respective upstream services when requested by the user.
