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
      python\                 # CPython 3.12 embedded + runtime packages
      Backend\
      Windows\
      Resources\
      ffmpeg.exe
      Start.cmd
      Start.ps1
      LICENSE
      README_RU.md

Папку можно переместить на другой компьютер с Windows x64. Пользователю не требуется отдельно устанавливать Python или запускать команды. На целевом ПК должен быть Microsoft Visual C++ Redistributable x64; сборка проверяет его версию и включает официальный установщик в support.

Для первого запуска использовать Start.cmd. Если системный VC++ runtime устарел, появится стандартный запрос UAC на его обновление.

## Запуск из исходников

После создания виртуального окружения и установки requirements.txt:

    python .\Windows\kranval_audio.py

Для запуска GUI из терминала Windows:

    .\.venv\Scripts\python.exe .\Windows\kranval_audio.py

## Архитектура

- kranval_audio.py — Windows UI, процессы FFmpeg и backend.
- ../Backend/backend.py — общий backend распознавания. Переменная KRANVAL_WHISPER_DEVICE позволяет запросить CPU или CUDA.
- ../Backend/model_manager.py — проверка кэша, загрузка весов и проверка SHA-256.
- FFmpeg — статическая LGPL-сборка, скачивается скриптом сборки и проверяется по checksum-файлу соответствующего релиза.

По умолчанию используется CPU PyTorch. Автоматический выбор CUDA включается только в CUDA-сборке PyTorch при доступном совместимом NVIDIA-драйвере.
