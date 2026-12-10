# Contributing

Thanks for considering a contribution to kranval audio.

## Before opening an issue

- Use the current app version and note your macOS version and Mac architecture.
- Include the selected model and language.
- Include the exact steps to reproduce the issue.
- Remove names, patient information, private recordings, transcripts and other personal data from logs and screenshots.

## Development setup

The app build uses a bundled Python runtime cache. On a clean development checkout run:

~~~bash
Scripts/build_python_runtime.sh
Scripts/build_app.sh
~~~

## Checks before a pull request

~~~bash
PYTHONPATH=build/python-runtime/site-packages build/python-runtime/python/bin/python3.12 -m unittest discover -s tests -v
zsh -n Scripts/build_python_runtime.sh
zsh -n Scripts/prune_embedded_python.sh
zsh -n Scripts/build_app.sh
zsh -n Scripts/package_dmg.sh
swiftc -parse-as-library -O \
  -target arm64-apple-macosx14.0 \
  -framework SwiftUI -framework AppKit -framework UniformTypeIdentifiers \
  -framework AVFoundation -framework CoreMedia -framework AudioToolbox \
  Sources/KranvalApp.swift Sources/AudioConverter.swift -o /tmp/kranval-audio-check
~~~

## Pull requests

- Keep changes focused.
- Explain user-visible changes and how they were tested.
- Do not commit generated build folders, model weights, caches, virtual environments, recordings or transcripts.
- Do not include API keys, access tokens, passwords or personal user data.
