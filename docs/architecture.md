# Architecture

## Application flow

1. SwiftUI presents the file picker, drag-and-drop target, model/language selectors, progress panels and editable transcript.
2. The app launches the bundled support script through macOS Process.
3. The shell script chooses the Python environment and invokes Backend/backend.py.
4. The backend calls either OpenAI Whisper or mlx-qwen3-asr.
5. The backend writes a UTF-8 TXT file beside the input and emits line-oriented status messages to the UI.
6. Backend/model_manager.py detects cached models and downloads missing model files.

## Runtime paths

The app prefers support scripts bundled at:

    kranval.app/Contents/Resources/kranval-support/

The current development environment is installed at:

    ~/Library/Application Support/kranval/venv

The UI has a compatibility fallback to the Application Support directory for older local installs.

## Model caches

- Whisper checkpoints are read from ~/.cache/whisper.
- Qwen checkpoints are read from the Hugging Face Hub cache.
- Neither cache belongs in the source repository or app bundle.

## Process protocol

The backend emits one record per line:

- STATUS:<message>
- PROGRESS:<fraction from 0 to 1>
- OUTPUT:<path to generated TXT>
- RESULT:<transcript text>

The model manager additionally emits:

- MODEL_STATUS:<model-id>:<loaded 0|1>:<cached bytes>
- DOWNLOAD_PROGRESS:<fraction>:<human-readable transfer details>
- ERROR:<message>

Keep protocol prefixes stable: the SwiftUI client parses them directly.
