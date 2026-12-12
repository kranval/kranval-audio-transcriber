# Windows 1.3.0 candidate — SHA-256 checksums

These checksums identify the locally prepared Windows x64 test-candidate assets. They are staged under `dist/release-assets/`. They have not yet been attached to the GitHub draft release. The Setup is unsigned.

| Artifact | Size | SHA-256 |
|---|---:|---|
| `kranval-audio-1.3.0-windows-x64-setup.exe` | 132,563,563 bytes | `37630a6027f9cf86e8880a5ae87bb8fe2e025c658ff6017d9bb52b7d85213d78` |
| `kranval-audio-1.3.0-ffmpeg-license-notices.zip` | 353,282 bytes | `c75af4adf8a855ef0ba98d97e80178b4ea85d5a18c8612d8afe58f2d1afd7e3e` |
| `kranval-audio-1.3.0-qt-source.zip` | 69,778,635 bytes | `66b1af930c26d6a43f6ca12124acdf41cb01217e83508d9dd7b45fb45028bd97` |
| `kranval-audio-1.3.0-ffmpeg-source.zip` | 18,344,427 bytes | `5db4ac32578fd624e3fa5e47caf8316be93924f3d214dd583e4e45e67c7e7d43` |

The companion `SHA256SUMS.txt` lists the exact four files prepared for the draft release.

On Windows, verify with `Get-FileHash .\kranval-audio-1.3.0-windows-x64-setup.exe -Algorithm SHA256` and compare against `SHA256SUMS.txt`. Do not run an installer whose hash does not match.
