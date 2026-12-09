# Privacy

kranval is designed for local transcription on the user's Mac.

## Media files

- Audio and video selected in the app are processed locally.
- Source recordings are not uploaded to kranval servers or a transcription API.
- The resulting UTF-8 text file is saved next to the source recording.
- The app does not include analytics, advertising, user accounts, or telemetry.

## Network connections

Network access is used for installation and optional model downloads:

- Homebrew downloads Python and FFmpeg when the user runs the dependency installer.
- Whisper model files are downloaded from the model host configured by OpenAI Whisper.
- Qwen3-ASR model files are downloaded from Hugging Face Hub.
- Standard package hosts are contacted when Python dependencies are installed or updated.

These connections transfer software and model files. They are not used to upload the user's source recordings.

## Local storage

- Application runtime and Python environment: ~/Library/Application Support/kranval/
- Whisper model cache: ~/.cache/whisper/
- Qwen model cache: Hugging Face Hub's standard local cache.

The user can remove downloaded models or the application support directory at any time. Removing model caches means the models must be downloaded again before they can be used.

## Changes

This notice describes the current 1.0.0 release candidate. Any future feature that changes data collection, remote processing, or network behavior must update this document before release.
