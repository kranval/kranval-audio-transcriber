# Windows 1.3.0 candidate — SHA-256 checksums

These checksums identify the locally prepared Windows x64 candidate artifacts. The binaries and source archives are **not yet attached to a public GitHub release**. The installer is unsigned.

| Artifact | Size | SHA-256 |
|---|---:|---|
| `kranval-audio-1.3.0-windows-x64-setup.exe` | 142 782 480 bytes | `863e549e0137eb821bca2dc342f76d41cdc74f633090c799861965861672cee5` |
| `kranval-audio-1.3.0-qt-source.zip` | 69 778 635 bytes | `66b1af930c26d6a43f6ca12124acdf41cb01217e83508d9dd7b45fb45028bd97` |
| `kranval-audio-1.3.0-ffmpeg-source.zip` | 18 344 427 bytes | `5db4ac32578fd624e3fa5e47caf8316be93924f3d214dd583e4e45e67c7e7d43` |

## Full release-assets manifest

The accompanying `SHA256SUMS.txt` lists all prepared files, including SBOM, audit, notices, installation guides and release notes. The manifest is regenerated after every asset change.

To verify on Windows, run `Get-FileHash .\kranval-audio-1.3.0-windows-x64-setup.exe -Algorithm SHA256` and compare the result with the table above.
