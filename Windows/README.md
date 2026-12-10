# kranval audio — Windows: сборка и устройство

Windows-версия предназначена для локальной расшифровки аудио и видео в Windows 10/11 x64. Интерфейс — PySide6, распознавание — Faster-Whisper/CTranslate2, медиа читает PyAV.

## Состояние Windows 1.3.0

Кандидат 1.3.0 собран, CPU-распознавание проверено, CUDA-путь протестирован на NVIDIA GeForce GTX 1650 с драйвером 621.47. Публичный установщик пока не выпущен: остаются вопросы лицензирования FFmpeg/x264/x265, Qt и provenance дополнительного NVIDIA runtime. См. [аудит](../docs/WINDOWS-RELEASE-AUDIT.md).

Не используй старый [Windows 1.2.0 preview](https://github.com/kranval/kranval-audio-transcriber/releases/tag/windows-v1.2.0-preview): в нём отсутствуют необходимые части установщиков.

## Состав пакета

- CPython 3.12.10 — встроенный runtime.
- Faster-Whisper 1.2.1 и CTranslate2 4.9.2 — CPU/GPU-распознавание.
- PyAV 18.1.1 — чтение аудио и видео.
- PySide6-Essentials 6.12.1 — интерфейс.
- Hugging Face Hub — загрузка выбранных моделей.
- Microsoft Visual C++ Redistributable x64.
- 7-Zip 7zr 26.06 — распаковка дополнительного CUDA runtime, проверяется по закреплённому SHA-256.

Веса моделей, PyTorch, CUDA и cuDNN не входят в основной Setup. Qwen3-ASR и MLX в Windows-сборке отсутствуют.

## Модели

| Код | Модель |
|---|---|
| `whisper-base` | Whisper Base |
| `whisper-small` | Whisper Small (рекомендуемая) |
| `whisper-medium` | Whisper Medium |
| `whisper-turbo` | Whisper Large-v3 Turbo |
| `whisper-large` | Whisper Large-v3 |

Репозитории и ревизии закреплены в `Windows/Backend/model_manager.py`.

## NVIDIA runtime

Для CTranslate2 4.9.x нужен драйвер NVIDIA 528.33 или новее. Программа ищет `nvidia-smi.exe` также в `%WINDIR%\System32`.

По запросу пользователя приложение скачивает архив CUDA 12 / cuDNN 8.9.7 размером 447,3 МиБ из стороннего проекта, проверяет SHA-256 и DLL, распаковывает через официальный 7-Zip 7zr 26.06 и выполняет проверку загрузки cuBLAS/cuDNN и обнаружения GPU. В архиве четыре библиотеки cuBLAS/cuBLASLt/cuDNN CNN inference/cuDNN Ops inference. Базовый `cudnn64_8.dll` поставляется с CTranslate2.

Перед началом загрузки приложение показывает условия NVIDIA CUDA EULA и cuDNN SLA. При ошибке preflight backend переключается на CPU. Результат теста на GTX 1650 с драйвером 621.47 подтверждает работоспособность GPU-пути для Whisper Base; он не является гарантией для всех GPU и моделей.

Архив размещён не NVIDIA, и две cuBLAS DLL в проверенном asset не имеют Authenticode-подписи. Не считай runtime частью официального Setup до завершения лицензионной и provenance-проверки.

## Сборка

Нужны Windows x64, Python 3.12 x64, Microsoft Visual C++ Redistributable x64 и Inno Setup 7.

Из PowerShell в корне репозитория:

```powershell
Set-ExecutionPolicy -Scope Process Bypass
.\Windows\build.ps1
```

Сборщик устанавливает инструменты из `Windows/requirements-build.lock.txt`, runtime из `Windows/requirements.lock.txt`, копирует Windows-специфичный backend из `Windows/Backend`, скачивает и проверяет VC++ Redistributable и 7-Zip, затем выполняет smoke test и создаёт portable ZIP и Setup EXE.

### Структура

- `Windows/kranval_audio.py` — GUI и выбор CPU/GPU.
- `Windows/gpu_runtime.py` — загрузка и проверка CUDA runtime.
- `Windows/Backend/backend.py` — Faster-Whisper/CTranslate2 backend.
- `Windows/Backend/model_manager.py` — загрузка моделей.
- `Windows/build.ps1` — сборка runtime, приложения и Setup.
- `Windows/installer.iss` — Inno Setup.
- `Windows/requirements*.txt` — прямые зависимости и lock-файлы.

Windows backend хранится в `Windows/Backend`, чтобы сборка не перезаписывала backend macOS в корневом `Backend`.
