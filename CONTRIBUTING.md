# Contributing

Thanks for considering a contribution to kranval.

## Before opening an issue

- Use the current app version and note your macOS version and Mac architecture.
- Include the selected model and language.
- Include the exact steps to reproduce the issue.
- Remove names, patient information, private recordings, transcripts and other personal data from logs and screenshots.

## Development setup

    Scripts/bootstrap_dev.sh

## Checks before a pull request

    python3 -m py_compile Backend/backend.py Backend/model_manager.py
    zsh -n Scripts/run_transcription.sh
    zsh -n Scripts/manage_model.sh
    zsh -n Scripts/bootstrap_dev.sh
    swiftc -parse-as-library -O \
      -framework SwiftUI -framework AppKit -framework UniformTypeIdentifiers \
      Sources/KranvalApp.swift -o /tmp/kranval-check

## Pull requests

- Keep changes focused.
- Explain user-visible changes and how they were tested.
- Do not commit generated build folders, model weights, caches, virtual environments, recordings or transcripts.
- Do not include API keys, access tokens, passwords or personal user data.
