# kranval audio — Windows

Windows-клиент для локальной расшифровки аудио и видео. Интерфейс построен на PySide6, распознавание использует тот же Python backend и модели Whisper, что и macOS-версия.

## Что поддерживается

- Windows x64.
- Whisper Base, Medium, Large-v3 и Large-v3 Turbo.
- Автоопределение языка, русский и английский.
- MP3, WAV, M4A, MP4, MOV, FLAC, OGG, OPUS, MKV, WEBM и другие форматы FFmpeg.
- Локальная обработка; после загрузки модели подключение к интернету не требуется.
- Текст сохраняется в TXT рядом с исходной записью.

Qwen3-ASR через MLX доступен только на macOS Apple Silicon и в Windows-интерфейсе пока не предлагается.

## Сборка

Нужны Windows x64, PowerShell 5.1 или новее, интернет для загрузки зависимостей и Microsoft Visual C++ Redistributable x64.

Из корня репозитория запустить:

    Set-ExecutionPolicy -Scope Process Bypass
    .\Windows\build.ps1

Сборка создаёт самодостаточную папку:

    dist\kranval audio\
      kranval audio.exe     # native launcher
      python\               # CPython 3.12 embedded + runtime packages
      Backend\
      Windows\
      Resources\
      ffmpeg.exe
      Start.cmd             # fallback launcher
      Start.ps1
      support\VC_redist.x64.exe
      LICENSE
      README_RU.md

Запускай kranval audio.exe. Если графический launcher не срабатывает, можно использовать Start.cmd.

Папку можно переместить на другой компьютер с Windows x64. Пользователю не требуется отдельно устанавливать Python или запускать команды. На целевом ПК должен быть Microsoft Visual C++ Redistributable x64; при необходимости launcher покажет стандартный запрос UAC и установит официальный runtime из папки support.

## Запуск из исходников

После создания виртуального окружения и установки requirements.txt:

    python .\Windows\kranval_audio.py

Для запуска GUI из терминала Windows:

    .\.venv\Scripts\python.exe .\Windows\kranval_audio.py

## Архитектура

- kranval_audio.py — Windows UI, процессы FFmpeg и backend.
- launcher.py — небольшой native launcher, который проверяет системный runtime и запускает embedded Python.
- ../Backend/backend.py — общий backend распознавания. Переменная KRANVAL_WHISPER_DEVICE позволяет запросить CPU или CUDA.
- ../Backend/model_manager.py — проверка кэша, загрузка весов и проверка SHA-256.
- FFmpeg — статическая LGPL-сборка, скачивается скриптом сборки и проверяется по checksum-файлу соответствующего релиза.

По умолчанию используется CPU PyTorch. Автоматический выбор CUDA включается только в CUDA-сборке PyTorch при доступном совместимом NVIDIA-драйвере.
