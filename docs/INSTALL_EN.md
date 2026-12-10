# Installing kranval audio on macOS

This guide is for the current public macOS preview, version 1.1.0.

## Requirements

- Apple Silicon Mac (M1 or newer).
- macOS 14 or newer.
- Internet access for the first download of a speech model.

Python, FFmpeg, Homebrew and other package managers are not required.

## Install the app

1. Download the DMG from the [official macOS 1.1.0 release](https://github.com/kranval/kranval-audio-transcriber/releases/tag/unsigned-v1.1.0).
2. Open the DMG.
3. Drag **kranval audio.app** to **Applications**.
4. Eject the mounted disk image.
5. Launch kranval audio from Applications.

The app includes CPython, Whisper, PyTorch, MLX, Qwen3-ASR and FFmpeg 8.1.4. AVFoundation is tried first; the bundled FFmpeg decoder automatically handles formats macOS cannot read. Model weights are downloaded separately from the app.

## Allow the first launch in Gatekeeper

The public preview is ad-hoc signed and has not been notarized by Apple. macOS may show a security warning the first time you open it.

1. Try to open kranval audio once and close the warning.
2. Open **System Settings → Privacy & Security**.
3. In the Security section, select **Open Anyway** next to the kranval audio warning.
4. Confirm **Open** and launch the app again.

This approval applies only to kranval audio. Do not disable Gatekeeper globally. Alternatively, Control-click `kranval audio.app` in Finder, choose **Open**, and confirm.

## Download a speech model

On first launch, choose Whisper or Qwen3-ASR and click **Download model**. Model files are stored in the user's cache and reused on later launches. They are not included in the DMG.

## Windows status

The Windows 1.3.0 build has been tested, but its public installer is not yet released while bundled binary-component licenses and the optional CUDA runtime source are reviewed. Do not install the older [incomplete Windows 1.2.0 preview](https://github.com/kranval/kranval-audio-transcriber/releases/tag/windows-v1.2.0-preview).

For the current Windows guide, see [INSTALL_WINDOWS_EN.md](INSTALL_WINDOWS_EN.md).
