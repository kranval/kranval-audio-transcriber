# kranval audio 1.3.0 — Windows test candidate

## Included

- Embedded CPython 3.12.16.
- Faster-Whisper 1.2.1 and CTranslate2 4.4.0.
- PyAV is removed from the Windows runtime. Media is decoded by a separate FFmpeg 9.1 process to mono 16 kHz float32 PCM.
- Reduced Qt runtime: QtCore, QtGui, QtWidgets and Windows platform plugin.
- Whisper model weights are downloaded separately.
- CUDA/cuDNN are not included in the base Setup. The optional NVIDIA runtime is downloaded only after explicit acceptance of NVIDIA terms.

## Build-host verification

| Check | Result |
|---|---|
| Unit/regression suite | 27/27 PASS |
| Python compilation and PowerShell parser | PASS |
| Ten media formats decoded | PASS |
| Embedded runtime and Qt MainWindow smoke | PASS |
| Installed launcher and visible application window | PASS |
| Real CPU transcription | PASS |
| Silent installation | PASS |
| Complete uninstall; model cache and user data preserved | PASS |
| CTranslate2 detected GTX 1650 | PASS |
| Actual CUDA transcription | NOT TESTED |

GPU detection does not prove that CUDA inference works. Test an actual transcription after installing/connecting CUDA and cuDNN.

## Package size

- Setup EXE: 142,781,201 bytes (about 136.1 MiB).
- Fresh installation: about 461 MiB.
- Embedded Python: 3.12.16.
- Whisper Base model: downloaded separately.

The installer is unsigned. Windows SmartScreen may show an unknown-publisher warning. Verify the SHA-256 in SHA256SUMS.txt before running Setup.

## Remaining checks

1. Confirm actual CUDA transcription on independent NVIDIA computers.
2. Complete an individual license review of every external library included in the FFmpeg DLLs.

Until these checks are complete, this build remains a test candidate.