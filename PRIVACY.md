# Privacy

kranval audio performs transcription locally on the Mac after the selected model has been downloaded.

## What stays on the Mac

- Source audio and video files are opened and decoded locally through AVFoundation.
- Audio normalization, inference and transcript generation run locally.
- Generated TXT transcripts are saved beside the source file when the user requests transcription.
- Model weights and runtime caches are stored in the user's home directory.

## Network access

The app connects to model distribution services only when a user requests a model download:

- OpenAI-hosted Whisper model files.
- Hugging Face Hub for Qwen3-ASR model snapshots.

kranval audio does not upload source recordings or generated transcripts to a transcription API. It does not include analytics, telemetry or advertising SDKs.

## Runtime and local storage

The CPython runtime and recognition dependencies are embedded in kranval audio.app. No global Python, Homebrew or FFmpeg installation is performed. The app does not modify system Python or other package-manager environments.

Model caches use the standard engine locations:

- Whisper: ~/.cache/whisper
- Qwen: Hugging Face Hub cache in ~/.cache/huggingface/hub

Temporary normalized audio is written to a per-job folder under the macOS temporary directory and removed when transcription finishes or is cancelled.

## Data retention

The user controls the source files, downloaded model caches and transcript files. Uninstalling the app does not automatically delete model caches or transcripts; these can be removed separately by the user.
